/* Triggers: regras que um CHECK ou uma FK não conseguem garantir sozinhos,
   porque precisam de olhar para outras linhas/tabelas.
   Correr depois do DDL e das UDFs (o primeiro trigger usa fn_LugaresLivres).

   Todos são AFTER: a linha já foi escrita; se a regra falhar,
   RAISERROR + ROLLBACK TRAN anula a operação (como no exemplo das aulas).
   Usamos EXISTS sobre a tabela "inserted" para funcionar também com INSERTs
   de várias linhas de uma vez. */

-- 1) Uma cela não pode ter mais presos do que a sua capacidade
CREATE OR ALTER TRIGGER Prisao.TR_CapacidadeCela
ON Prisao.Ocupacao
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        WHERE i.dataFim IS NULL
          AND Prisao.fn_LugaresLivres(i.idBloco, i.numCela) < 0
    )
    BEGIN
        RAISERROR ('A cela já está cheia.', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO

-- 2) Uma visita não pode ser antes da data em que o visitante foi autorizado
--    (que o visitante TEM de estar autorizado já é garantido pela FK Visita -> Autorizacao)
CREATE OR ALTER TRIGGER Prisao.TR_VisitaAposAutorizacao
ON Prisao.Visita
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN Prisao.Autorizacao AS a
          ON a.idPreso = i.idPreso AND a.idVisitante = i.idVisitante
        WHERE CAST(i.dataHora AS DATE) < a.dataAutorizacao
    )
    BEGIN
        RAISERROR ('A visita não pode ser antes da data de autorização.', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO

-- 3) Um guarda não pode estar em dois turnos que se sobrepõem no mesmo dia
--    (no MESMO turno já não pode estar duas vezes por causa da PK (idGuarda, idTurno))
CREATE OR ALTER TRIGGER Prisao.TR_TurnosSobrepostos
ON Prisao.Destacamento
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM inserted AS i
        JOIN Prisao.Turno AS tNovo ON tNovo.idTurno = i.idTurno
        JOIN Prisao.Destacamento AS d ON d.idGuarda = i.idGuarda AND d.idTurno <> i.idTurno
        JOIN Prisao.Turno AS tOutro ON tOutro.idTurno = d.idTurno
        WHERE tNovo.data = tOutro.data
          AND tNovo.horaInicio < tOutro.horaFim
          AND tOutro.horaInicio < tNovo.horaFim
    )
    BEGIN
        RAISERROR ('Este guarda já está destacado num turno que se sobrepõe a este.', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO

-- 4, 5 e 6) Especialização DISJUNTA: uma pessoa só pode ter UM papel
--    (Preso, Visitante ou Funcionário). Guarda não conta: é subclasse de Funcionário.
--    Precisa de um trigger em cada subclasse, porque a pessoa pode ser inserida por qualquer lado.
CREATE OR ALTER TRIGGER Prisao.TR_DisjuntaPreso
ON Prisao.Preso
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Visitante AS v ON v.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Funcionario AS f ON f.idPessoa = i.idPessoa)
    BEGIN
        RAISERROR ('Esta pessoa já é visitante ou funcionário (só pode ter um papel).', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_DisjuntaVisitante
ON Prisao.Visitante
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Preso AS p ON p.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Funcionario AS f ON f.idPessoa = i.idPessoa)
    BEGIN
        RAISERROR ('Esta pessoa já é preso ou funcionário (só pode ter um papel).', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_DisjuntaFuncionario
ON Prisao.Funcionario
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Preso AS p ON p.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i JOIN Prisao.Visitante AS v ON v.idPessoa = i.idPessoa)
    BEGIN
        RAISERROR ('Esta pessoa já é preso ou visitante (só pode ter um papel).', 16, 1);
        ROLLBACK TRAN;
    END
END;
GO
