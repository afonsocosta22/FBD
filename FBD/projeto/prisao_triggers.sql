/* Regras que dependem de várias linhas/tabelas.
   Requer DDL e views. Todas as verificações suportam INSERT/UPDATE de várias linhas.
   UPDLOCK + HOLDLOCK mantém as leituras de validação protegidas até ao fim da
   transação. Em concorrência, um deadlock deve ser tratado repetindo a operação
   completa. Para este projeto pequeno, privilegia-se a clareza à concorrência.
   Os triggers validam novas alterações; para dados antigos usar também os testes.
*/
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER TRIGGER Prisao.TR_OcupacaoSobreposta
ON Prisao.Ocupacao
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    -- NULL significa ocupação atual, não uma reserva para o futuro.
    IF EXISTS (SELECT 1 FROM inserted WHERE dataInicio > CAST(GETDATE() AS DATE))
        THROW 51003, N'A ocupação não pode começar numa data futura.', 1;
    IF EXISTS (SELECT 1 FROM inserted WHERE dataFim > CAST(GETDATE() AS DATE))
        THROW 51003, N'Uma ocupação ainda em curso deve ter dataFim igual a NULL.', 1;

    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN Prisao.Ocupacao AS o WITH (UPDLOCK, HOLDLOCK)
          ON o.idPreso = i.idPreso AND o.dataInicio <> i.dataInicio
        WHERE i.dataInicio <= COALESCE(o.dataFim, CONVERT(DATE, '99991231', 112))
          AND o.dataInicio <= COALESCE(i.dataFim, CONVERT(DATE, '99991231', 112))
    )
        THROW 51001, N'Um preso não pode ter ocupações com datas sobrepostas.', 1;
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_CapacidadeCela
ON Prisao.Ocupacao
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    -- O máximo de ocupantes só pode aumentar no início de uma ocupação.
    -- Verificar esses dias também deteta sobrelotação no histórico fechado.
    IF EXISTS (
        SELECT 1
        FROM Prisao.Cela AS c WITH (UPDLOCK, HOLDLOCK)
        JOIN (SELECT DISTINCT idBloco, numCela FROM inserted) AS a
          ON a.idBloco = c.idBloco AND a.numCela = c.numero
        JOIN Prisao.Ocupacao AS inicio WITH (UPDLOCK, HOLDLOCK)
          ON inicio.idBloco = c.idBloco AND inicio.numCela = c.numero
        CROSS APPLY (
            SELECT COUNT_BIG(*) AS total
            FROM Prisao.Ocupacao AS o WITH (UPDLOCK, HOLDLOCK)
            WHERE o.idBloco = c.idBloco AND o.numCela = c.numero
              AND o.dataInicio <= inicio.dataInicio
              AND (o.dataFim IS NULL OR o.dataFim >= inicio.dataInicio)
        ) AS lotacao
        WHERE lotacao.total > c.capacidade
    )
        THROW 51002, N'A capacidade da cela seria excedida num período de ocupação.', 1;
END;
GO

-- Também validar o outro lado da regra: alterar a capacidade da própria cela.
CREATE OR ALTER TRIGGER Prisao.TR_AlterarCapacidadeCela
ON Prisao.Cela
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(capacidade) RETURN;
    IF EXISTS (
        SELECT 1 FROM inserted AS c
        JOIN Prisao.Ocupacao AS inicio WITH (UPDLOCK, HOLDLOCK)
          ON inicio.idBloco = c.idBloco AND inicio.numCela = c.numero
        CROSS APPLY (
            SELECT COUNT_BIG(*) AS total
            FROM Prisao.Ocupacao AS o WITH (UPDLOCK, HOLDLOCK)
            WHERE o.idBloco = c.idBloco AND o.numCela = c.numero
              AND o.dataInicio <= inicio.dataInicio
              AND (o.dataFim IS NULL OR o.dataFim >= inicio.dataInicio)
        ) AS lotacao
        WHERE lotacao.total > c.capacidade
    )
        THROW 51002, N'A capacidade não pode ficar abaixo da ocupação registada.', 1;
END;
GO

-- Especialização disjunta acordada pelo grupo. Guarda continua a ser Funcionário.
CREATE OR ALTER TRIGGER Prisao.TR_EspecializacaoPreso
ON Prisao.Preso
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i
               JOIN Prisao.Visitante AS v WITH (UPDLOCK, HOLDLOCK) ON v.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i
                  JOIN Prisao.Funcionario AS f WITH (UPDLOCK, HOLDLOCK) ON f.idPessoa = i.idPessoa)
        THROW 51010, N'Uma pessoa só pode ser Preso, Visitante ou Funcionário.', 1;
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_EspecializacaoVisitante
ON Prisao.Visitante
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i
               JOIN Prisao.Preso AS p WITH (UPDLOCK, HOLDLOCK) ON p.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i
                  JOIN Prisao.Funcionario AS f WITH (UPDLOCK, HOLDLOCK) ON f.idPessoa = i.idPessoa)
        THROW 51010, N'Uma pessoa só pode ser Preso, Visitante ou Funcionário.', 1;
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_EspecializacaoFuncionario
ON Prisao.Funcionario
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted AS i
               JOIN Prisao.Preso AS p WITH (UPDLOCK, HOLDLOCK) ON p.idPessoa = i.idPessoa)
       OR EXISTS (SELECT 1 FROM inserted AS i
                  JOIN Prisao.Visitante AS v WITH (UPDLOCK, HOLDLOCK) ON v.idPessoa = i.idPessoa)
        THROW 51010, N'Uma pessoa só pode ser Preso, Visitante ou Funcionário.', 1;
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_DataAutorizacao
ON Prisao.Visita
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN Prisao.Autorizacao AS a WITH (UPDLOCK, HOLDLOCK)
          ON a.idPreso = i.idPreso AND a.idVisitante = i.idVisitante
        WHERE i.dataHora < CAST(a.dataAutorizacao AS DATETIME2(0))
    )
        THROW 51020, N'A visita não pode ocorrer antes da autorização.', 1;
    -- A existência da autorização é assegurada pela FK_Visita_Autorizacao.
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_AlterarDataAutorizacao
ON Prisao.Autorizacao
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN Prisao.Visita AS v WITH (UPDLOCK, HOLDLOCK)
          ON v.idPreso = i.idPreso AND v.idVisitante = i.idVisitante
        WHERE v.dataHora < CAST(i.dataAutorizacao AS DATETIME2(0))
    )
        THROW 51020, N'A nova data de autorização invalidaria visitas já registadas.', 1;
END;
GO

CREATE OR ALTER TRIGGER Prisao.TR_ValidarDestacamentos
ON Prisao.Destacamento
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN Prisao.vw_Turnos AS ti WITH (UPDLOCK, HOLDLOCK) ON ti.idTurno = i.idTurno
        JOIN Prisao.Destacamento AS d WITH (UPDLOCK, HOLDLOCK)
          ON d.idGuarda = i.idGuarda AND d.idTurno <> i.idTurno
        JOIN Prisao.vw_Turnos AS td WITH (UPDLOCK, HOLDLOCK) ON td.idTurno = d.idTurno
        WHERE ti.inicio < td.fim AND td.inicio < ti.fim
    )
        THROW 51030, N'O guarda já está destacado num turno com horário sobreposto.', 1;
END;
GO

-- Editar o horário de um turno existente também pode criar uma sobreposição.
CREATE OR ALTER TRIGGER Prisao.TR_ValidarTurnos
ON Prisao.Turno
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM inserted AS i
        JOIN Prisao.Destacamento AS d1 WITH (UPDLOCK, HOLDLOCK) ON d1.idTurno = i.idTurno
        JOIN Prisao.vw_Turnos AS t1 WITH (UPDLOCK, HOLDLOCK) ON t1.idTurno = d1.idTurno
        JOIN Prisao.Destacamento AS d2 WITH (UPDLOCK, HOLDLOCK)
          ON d2.idGuarda = d1.idGuarda AND d2.idTurno <> d1.idTurno
        JOIN Prisao.vw_Turnos AS t2 WITH (UPDLOCK, HOLDLOCK) ON t2.idTurno = d2.idTurno
        WHERE t1.inicio < t2.fim AND t2.inicio < t1.fim
    )
        THROW 51030, N'A alteração do turno criaria horários sobrepostos para um guarda.', 1;
END;
GO

-- Uma condenação existente não pode perder o seu último crime.
-- A inserção inicial de condenação + crimes é atómica em RegistarCondenacao.
CREATE OR ALTER TRIGGER Prisao.TR_CondenacaoManterCrime
ON Prisao.Condenacao_Crime
AFTER DELETE, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1 FROM deleted AS d
        JOIN Prisao.Condenacao AS c WITH (UPDLOCK, HOLDLOCK) ON c.idCondenacao = d.idCondenacao
        WHERE NOT EXISTS (
            SELECT 1 FROM Prisao.Condenacao_Crime AS cc WITH (UPDLOCK, HOLDLOCK)
            WHERE cc.idCondenacao = c.idCondenacao
        )
    )
        THROW 51040, N'Uma condenação tem de manter pelo menos um crime associado.', 1;
END;
GO
