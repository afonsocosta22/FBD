/* Dados fictícios de demonstração. Selecionar a BD de destino no SSMS.
   Executar UMA vez, imediatamente após criar tabelas novas e instalar triggers.
   Não muda a base de dados selecionada (também pode ser usada p1g7_Teste).
   Todos os INSERTs são confirmados em conjunto ou anulados em conjunto. */
SET NOCOUNT ON;
SET XACT_ABORT ON;
IF DB_NAME() IN (N'master', N'model', N'msdb', N'tempdb')
    THROW 51200, N'Selecione a base de dados do projeto.', 1;
IF EXISTS (
    SELECT 1 FROM sys.identity_columns AS ic
    JOIN sys.tables AS t ON t.object_id = ic.object_id
    WHERE t.schema_id = SCHEMA_ID(N'Prisao') AND ic.last_value IS NOT NULL
)
    THROW 51202, N'Os dados de exemplo exigem tabelas novas, com identidades ainda não utilizadas.', 1;

BEGIN TRY
BEGIN TRANSACTION;

-- 1. PESSOA
INSERT INTO Prisao.Pessoa
(NIF, nome, dataNascimento, rua, codPostal, localidade)
VALUES
('900000001', 'Ricardo Ferreira', '1992-04-10', 'Rua das Flores', '3800-100', 'Aveiro'),
('900000002', 'Miguel Sousa', '1988-08-21', 'Rua Central', '4000-100', 'Porto'),
('900000003', 'Pedro Martins', '1987-11-18', 'Rua Nova', '4700-100', 'Braga'),
('900000004', 'Ana Silva', '1990-05-15', 'Rua da Universidade', '3000-100', 'Coimbra'),
('900000005', 'Joana Costa', '1995-06-20', 'Rua do Sol', '3800-200', 'Aveiro'),
('900000006', 'Marta Pinto', '1991-04-14', 'Rua do Parque', '3500-100', 'Viseu'),
('900000007', 'Carlos Mendes', '1980-02-12', 'Rua Nova', '3800-300', 'Aveiro'),
('900000008', 'Sofia Rocha', '1984-09-03', 'Rua da Liberdade', '4000-200', 'Porto'),
('900000009', 'Helena Faria', '1983-03-30', 'Rua Principal', '3500-200', 'Viseu');


-- 2. PESSOA_CONTACTO
INSERT INTO Prisao.Pessoa_Contacto
(idPessoa, contacto)
VALUES
(1, '910000001'),
(2, '910000002'),
(3, '910000003'),
(4, '910000004'),
(4, 'ana.silva@exemplo.pt'),
(5, '910000005'),
(5, 'afonsoalves@azores.pt'),
(6, '910000006'),
(7, '910000007'),
(8, '910000008'),
(9, '910000009');


-- 3. PRESO
INSERT INTO Prisao.Preso
(idPessoa, numRecluso, estado, nivelPerigosidade)
VALUES
(1, 'R001', 'condenado', 3),
(2, 'R002', 'preventivo', 2),
(3, 'R003', 'condenado', 4);


-- 4. VISITANTE
INSERT INTO Prisao.Visitante (idPessoa, dataRegisto)
VALUES
(4, '2026-09-10'),
(5, '2026-09-11'),
(6, '2026-09-12');


-- 5. FUNCIONARIO
INSERT INTO Prisao.Funcionario
(idPessoa, numFuncionario, dataAdmissao, cargo)
VALUES
(7, 101, '2010-06-01', 'Guarda'),
(8, 102, '2015-03-15', 'Guarda'),
(9, 103, '2018-01-08', 'Administrativa');


-- 6. GUARDA
INSERT INTO Prisao.Guarda (idPessoa, patente)
VALUES
(7, 'Guarda Principal'),
(8, 'Guarda');


-- 7. BLOCO
INSERT INTO Prisao.Bloco (nome, nivelSeguranca)
VALUES
('Bloco A', 'medio'),
('Bloco B', 'maximo');


-- 8. CELA
INSERT INTO Prisao.Cela
(idBloco, numero, capacidade, tipo)
VALUES
(1, 1, 2, 'partilhada'),
(1, 2, 1, 'individual'),
(2, 1, 1, 'individual'),
(2, 2, 2, 'partilhada');


-- 9. OCUPACAO
INSERT INTO Prisao.Ocupacao
(idBloco, numCela, idPreso, dataInicio, dataFim)
VALUES
(1, 1, 1, '2026-01-10', '2026-04-30'),
(2, 1, 1, '2026-05-01', NULL),
(1, 1, 2, '2026-03-05', NULL),
(2, 2, 3, '2026-07-01', NULL);


-- 10. CRIME
INSERT INTO Prisao.Crime
(codCrime, designacao, artigoCP)
VALUES
('CR01', 'Furto', 'Art. 203'),
('CR02', 'Roubo', 'Art. 210'),
('CR03', 'Burla', 'Art. 217');


-- 11. CONDENACAO
INSERT INTO Prisao.Condenacao
(numProcesso, tribunal, dataSentenca, penaMeses, idPreso)
VALUES
('PROC-001', 'Tribunal de Aveiro', '2025-09-03', 24, 1),
('PROC-002', 'Tribunal de Braga', '2026-05-10', 36, 3);


-- 12. CONDENACAO_CRIME
INSERT INTO Prisao.Condenacao_Crime
(idCondenacao, codCrime)
VALUES
(1, 'CR01'),
(1, 'CR02'),
(2, 'CR03');


-- 13. AUTORIZACAO
INSERT INTO Prisao.Autorizacao
(idPreso, idVisitante, grauParentesco, dataAutorizacao)
VALUES
(1, 4, 'irma', '2026-10-01'),
(2, 5, 'amiga', '2026-10-01'),
(3, 6, 'prima', '2026-10-01'),
(3, 4, 'amiga', '2026-10-01');


-- 14. VISITA
INSERT INTO Prisao.Visita
(dataHora, duracaoMin, idPreso, idVisitante, idGuarda)
VALUES
('2026-11-08T10:00:00', 45, 1, 4, 7),
('2026-11-08T11:00:00', 30, 2, 5, 8),
('2026-11-08T14:00:00', 40, 3, 6, 7),
('2026-11-09T10:00:00', 45, 1, 4, 7),
('2026-11-09T11:00:00', 30, 2, 5, 8);


-- 15. TURNO
INSERT INTO Prisao.Turno
(data, horaInicio, horaFim)
VALUES
('2026-11-08', '08:00', '16:00'),
('2026-11-08', '16:00', '23:59'),
('2026-11-09', '08:00', '16:00');


-- 16. DESTACAMENTO
INSERT INTO Prisao.Destacamento
(idTurno, idGuarda, idBloco)
VALUES
(1, 7, 2),
(1, 8, 1),
(2, 7, 2),
(3, 7, 2),
(3, 8, 1);
COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
