
USE p1g7;
GO

-- 1. PESSOA
INSERT INTO Prisao.Pessoa
(NIF, nome, dataNascimento, rua, codPostal, localidade)
VALUES
('900000001', 'Ricardo Ferreira', '1992-04-10', 'Rua das Flores', '3800-100', 'Aveiro'),
('900000002', 'Miguel Sousa', '1988-08-21', 'Rua Central', '4000-100', 'Porto'),
('900000003', 'Ana Silva', '1990-05-15', 'Rua da Universidade', '3000-100', 'Coimbra'),
('900000004', 'Joana Costa', '1995-06-20', 'Rua do Sol', '3800-200', 'Aveiro'),
('900000005', 'Carlos Mendes', '1980-02-12', 'Rua Nova', '3800-300', 'Aveiro'),
('900000006', 'Sofia Rocha', '1984-09-03', 'Rua da Liberdade', '4000-200', 'Porto');


-- 2. PESSOA_CONTACTO
INSERT INTO Prisao.Pessoa_Contacto
(idPessoa, contacto)
VALUES
(1, '910000001'),
(2, '910000002'),
(3, '910000003'),
(4, '910000004'),
(5, '910000005'),
(6, '910000006');


-- 3. PRESO
INSERT INTO Prisao.Preso
(idPessoa, numRecluso, estado, nivelPerigosidade)
VALUES
(1, 'R001', 'condenado', 3),
(2, 'R002', 'preventivo', 2);


-- 4. VISITANTE
INSERT INTO Prisao.Visitante
(idPessoa, dataRegisto)
VALUES
(3, '2026-09-10'),
(4, '2026-09-11');


-- 5. FUNCIONARIO
INSERT INTO Prisao.Funcionario
(idPessoa, numFuncionario, dataAdmissao, cargo)
VALUES
(5, 101, '2010-06-01', 'Guarda'),
(6, 102, '2015-03-15', 'Guarda');


-- 6. GUARDA
INSERT INTO Prisao.Guarda
(idPessoa, patente)
VALUES
(5, 'Guarda Principal'),
(6, 'Guarda');


-- 7. BLOCO
INSERT INTO Prisao.Bloco
(nome, nivelSeguranca)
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
(1, 1, 2, '2026-03-05', NULL);


-- 10. CRIME
INSERT INTO Prisao.Crime
(codCrime, designacao, artigoCP)
VALUES
('CR01', 'Furto', NULL),
('CR02', 'Roubo', NULL),
('CR03', 'Burla', NULL);


-- 11. CONDENACAO
INSERT INTO Prisao.Condenacao
(numProcesso, tribunal, dataSentenca, penaMeses, idPreso)
VALUES
('PROC-001', 'Tribunal de Aveiro', '2025-09-03', 24, 1);


-- 12. CONDENACAO_CRIME
INSERT INTO Prisao.Condenacao_Crime
(idCondenacao, codCrime)
VALUES
(1, 'CR01'),
(1, 'CR02');


-- 13. AUTORIZACAO
INSERT INTO Prisao.Autorizacao
(idPreso, idVisitante, grauParentesco, dataAutorizacao)
VALUES
(1, 3, 'irma', '2026-10-01'),
(2, 4, 'amiga', '2026-10-01'),
(1, 4, 'prima', '2026-10-01');


-- 14. VISITA
INSERT INTO Prisao.Visita
(dataHora, duracaoMin, idPreso, idVisitante, idGuarda)
VALUES
('2026-11-08T10:00:00', 45, 1, 3, 5),
('2026-11-08T11:00:00', 30, 1, 3, 5),
('2026-11-08T12:00:00', 60, 2, 4, 6);


-- 15. TURNO
INSERT INTO Prisao.Turno
(data, horaInicio, horaFim)
VALUES
('2026-11-08', '08:00', '16:00'),
('2026-11-08', '16:00', '00:00');


-- 16. DESTACAMENTO
INSERT INTO Prisao.Destacamento
(idTurno, idGuarda, idBloco)
VALUES
(1, 5, 2),
(1, 6, 1),
(2, 5, 1);
