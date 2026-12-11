/* Testes manuais. Correr com os dados de prisao_insert.sql já carregados.
   Selecionar UM bloco de cada vez e carregar em F5 (Execute).

   PARTE A: cada comando TEM de dar erro (é a BD a proteger-se).
   PARTE B: cada comando tem de funcionar. Estão dentro de BEGIN TRAN ... ROLLBACK
            para não estragar os dados de demonstração. */

/* =========================== PARTE A: devem falhar =========================== */

-- A1. NIF repetido -> erro UNIQUE (UQ_Pessoa_NIF)
INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento) VALUES ('900000001', N'Duplicado', '1980-01-01');

-- A2. NIF com letras -> erro CHECK (CK_Pessoa_NIF)
INSERT INTO Prisao.Pessoa (NIF, nome, dataNascimento) VALUES ('ABC000001', N'Inválido', '1980-01-01');

-- A3. Nível de perigosidade fora de 1..5 -> erro CHECK (CK_Preso_Nivel)
INSERT INTO Prisao.Preso (idPessoa, numRecluso, estado, nivelPerigosidade) VALUES (4, 'R099', 'preventivo', 9);

-- A4. Segunda cela atual para o mesmo preso -> erro UNIQUE (UQ_Ocupacao_Ativa)
INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim) VALUES (1, 2, 1, '2026-11-01', NULL);

-- A5. dataFim antes de dataInicio -> erro CHECK (CK_Ocupacao_Datas)
INSERT INTO Prisao.Ocupacao (idBloco, numCela, idPreso, dataInicio, dataFim) VALUES (1, 2, 3, '2026-05-10', '2026-05-01');

-- A6. Transferir para uma cela cheia (Bloco B, cela 1, capacidade 1, já tem o R001) -> trigger TR_CapacidadeCela
--     A SP faz ROLLBACK: o R003 continua na cela onde estava.
EXEC Prisao.TransferirPreso @idPreso = 3, @idBlocoDestino = 2, @numCelaDestino = 1, @dataTransferencia = '2026-11-20';
SELECT * FROM Prisao.vw_OcupacoesAtuais WHERE idPreso = 3;   -- continua no Bloco B, cela 2

-- A7. Visita de alguém que não está autorizado (Ana -> preso 2) -> erro FK (FK_Visita_Autorizacao)
INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda) VALUES ('2026-11-10T10:00', 30, 2, 4, 7);

-- A8. Visita antes da data de autorização (autorizada a 2026-10-01) -> trigger TR_VisitaAposAutorizacao
INSERT INTO Prisao.Visita (dataHora, duracaoMin, idPreso, idVisitante, idGuarda) VALUES ('2026-09-01T10:00', 30, 1, 4, 7);

-- A9. O mesmo guarda em dois blocos no mesmo turno -> erro PK (PK_Destacamento)
INSERT INTO Prisao.Destacamento (idTurno, idGuarda, idBloco) VALUES (1, 7, 1);

-- A10. Guarda em dois turnos sobrepostos (a Sofia já está no turno 08:00-16:00) -> trigger TR_TurnosSobrepostos
BEGIN TRAN;
    INSERT INTO Prisao.Turno (data, horaInicio, horaFim) VALUES ('2026-11-08', '12:00', '20:00');
    INSERT INTO Prisao.Destacamento (idTurno, idGuarda, idBloco) VALUES (SCOPE_IDENTITY(), 8, 1);
IF @@TRANCOUNT > 0 ROLLBACK TRAN;

-- A11. Turno que acaba antes de começar -> erro CHECK (CK_Turno_Horas)
INSERT INTO Prisao.Turno (data, horaInicio, horaFim) VALUES ('2026-11-10', '16:00', '08:00');

-- A12. Especialização disjunta: a Ana (visitante) não pode passar também a preso -> trigger TR_DisjuntaPreso
INSERT INTO Prisao.Preso (idPessoa, numRecluso, estado, nivelPerigosidade) VALUES (4, 'R099', 'preventivo', 1);

-- A13. Nem o R001 (preso) pode ser registado como visitante -> trigger TR_DisjuntaVisitante
INSERT INTO Prisao.Visitante (idPessoa) VALUES (1);

-- A14. Turno que acaba antes de começar, agora pela SP -> erro CHECK (CK_Turno_Horas)
EXEC Prisao.CriarTurno @data = '2026-12-01', @horaInicio = '16:00', @horaFim = '08:00';

-- A15. Destacar o Carlos para o Bloco A no turno 1, onde já está no Bloco B -> erro PK (PK_Destacamento)
EXEC Prisao.DestacarGuarda @idGuarda = 7, @idBloco = 1, @idTurno = 1;


/* ========================== PARTE B: devem funcionar ========================== */

-- B1. Registar um preso novo com a SP (cria Pessoa + Preso + Ocupacao de uma vez)
BEGIN TRAN;
    DECLARE @novo INT;
    EXEC Prisao.RegistarPreso
         @NIF = '900000010', @nome = N'Tiago Lopes', @dataNascimento = '1993-02-02',
         @numRecluso = 'R004', @estado = 'preventivo', @nivelPerigosidade = 2,
         @idBloco = 1, @numCela = 2, @dataEntrada = '2026-11-15',
         @contacto = '910000010', @idPreso = @novo OUTPUT;
    SELECT @novo AS idNovoPreso;
    SELECT * FROM Prisao.vw_OcupacoesAtuais WHERE idPreso = @novo;
ROLLBACK TRAN;

-- B2. Transferir o R002 para o Bloco A, cela 2 (que está vazia)
BEGIN TRAN;
    EXEC Prisao.TransferirPreso @idPreso = 2, @idBlocoDestino = 1, @numCelaDestino = 2, @dataTransferencia = '2026-11-20';
    SELECT * FROM Prisao.Ocupacao WHERE idPreso = 2 ORDER BY dataInicio;   -- a antiga fechou a 2026-11-19
ROLLBACK TRAN;

-- B3. Condenar o R002 (estava preventivo) por Furto + Burla
BEGIN TRAN;
    DECLARE @cond INT;
    EXEC Prisao.RegistarCondenacao @idPreso = 2, @numProcesso = 'PROC-003', @tribunal = N'Tribunal do Porto',
         @dataSentenca = '2026-11-12', @penaMeses = 18, @codCrime = 'CR01', @idCondenacao = @cond OUTPUT;
    EXEC Prisao.AdicionarCrime @idCondenacao = @cond, @codCrime = 'CR03';
    SELECT * FROM Prisao.vw_Condenacoes WHERE idPreso = 2;
    SELECT numRecluso, estado FROM Prisao.Preso WHERE idPessoa = 2;        -- agora 'condenado'
ROLLBACK TRAN;

-- B4. UDFs
SELECT Prisao.fn_LugaresLivres(1, 1) AS lugaresLivres_A1;                 -- 1 (capacidade 2, 1 preso)
SELECT * FROM Prisao.fn_GuardasEmServico('2026-11-08', '10:30', NULL);     -- Carlos (B) e Sofia (A)
SELECT * FROM Prisao.fn_GuardasEmServico('2026-11-08', '18:00', 2);        -- só o Carlos

-- B5. Criar um turno novo e destacar a Sofia para o Bloco A nesse turno
BEGIN TRAN;
    EXEC Prisao.CriarTurno @data = '2026-12-01', @horaInicio = '08:00', @horaFim = '16:00';
    DECLARE @turno INT = (SELECT idTurno FROM Prisao.Turno WHERE data = '2026-12-01' AND horaInicio = '08:00');
    EXEC Prisao.DestacarGuarda @idGuarda = 8, @idBloco = 1, @idTurno = @turno;
    SELECT * FROM Prisao.fn_GuardasEmServico('2026-12-01', '10:00', NULL);     -- só a Sofia, no Bloco A
ROLLBACK TRAN;

-- B6. Registar um consultor (só Funcionario) e um guarda (Funcionario + Guarda)
BEGIN TRAN;
    EXEC Prisao.RegistarFuncionario @NIF = '900000011', @nome = N'Rui Teixeira', @dataNascimento = '1985-07-07',
         @numFuncionario = 104, @dataAdmissao = '2026-12-01', @cargo = N'Consultor';
    EXEC Prisao.RegistarFuncionario @NIF = '900000012', @nome = N'Paulo Reis', @dataNascimento = '1990-01-20',
         @numFuncionario = 105, @dataAdmissao = '2026-12-01', @cargo = N'Guarda', @patente = N'Guarda';
    SELECT pe.nome, f.cargo, g.patente
    FROM Prisao.Funcionario AS f
    JOIN Prisao.Pessoa AS pe ON pe.idPessoa = f.idPessoa
    LEFT JOIN Prisao.Guarda AS g ON g.idPessoa = f.idPessoa
    WHERE f.numFuncionario IN (104, 105);                                    -- o Rui sem patente, o Paulo com
ROLLBACK TRAN;

-- B7. Remover o R003 e todo o seu histórico (os outros presos ficam iguais)
BEGIN TRAN;
    EXEC Prisao.RemoverPreso @idPreso = 3, @numRecluso = 'R003';
    SELECT COUNT(*) AS pessoaR003 FROM Prisao.Pessoa WHERE idPessoa = 3;            -- 0
    SELECT COUNT(*) AS visitasR003 FROM Prisao.Visita WHERE idPreso = 3;            -- 0
    SELECT COUNT(*) AS condenacoesR001 FROM Prisao.Condenacao WHERE idPreso = 1;    -- 1
ROLLBACK TRAN;
