/* Consultas reutilizáveis. Executar na base de dados do projeto.
   Requer prisao_ddl.sql. CREATE OR ALTER permite voltar a executar. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER VIEW Prisao.vw_Presos AS
SELECT p.idPessoa AS idPreso, p.numRecluso, pe.NIF, pe.nome,
       pe.dataNascimento, pe.rua, pe.codPostal, pe.localidade,
       p.estado, p.nivelPerigosidade
FROM Prisao.Preso AS p
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa;
GO

CREATE OR ALTER VIEW Prisao.vw_OcupacoesAtuais AS
SELECT o.idPreso, p.numRecluso, pe.nome AS nomePreso,
       o.idBloco, b.nome AS nomeBloco, o.numCela, o.dataInicio
FROM Prisao.Ocupacao AS o
JOIN Prisao.Preso AS p ON p.idPessoa = o.idPreso
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa
JOIN Prisao.Bloco AS b ON b.idBloco = o.idBloco
WHERE o.dataFim IS NULL;
GO

CREATE OR ALTER VIEW Prisao.vw_LotacaoCelas AS
SELECT c.idBloco, b.nome AS nomeBloco, c.numero AS numCela,
       c.tipo, b.nivelSeguranca, c.capacidade,
       COUNT(o.idPreso) AS ocupantes,
       CONVERT(INT, c.capacidade) - COUNT(o.idPreso) AS lugaresLivres
FROM Prisao.Cela AS c
JOIN Prisao.Bloco AS b ON b.idBloco = c.idBloco
LEFT JOIN Prisao.Ocupacao AS o
    ON o.idBloco = c.idBloco AND o.numCela = c.numero AND o.dataFim IS NULL
GROUP BY c.idBloco, b.nome, c.numero, c.tipo, b.nivelSeguranca, c.capacidade;
GO

CREATE OR ALTER VIEW Prisao.vw_CelasDisponiveis AS
SELECT idBloco, nomeBloco, numCela, tipo, nivelSeguranca,
       capacidade, ocupantes, lugaresLivres
FROM Prisao.vw_LotacaoCelas
WHERE lugaresLivres > 0;
GO

CREATE OR ALTER VIEW Prisao.vw_Visitas AS
SELECT v.idVisita, v.dataHora, v.duracaoMin,
       DATEADD(MINUTE, v.duracaoMin, v.dataHora) AS dataHoraFim,
       v.idPreso, p.numRecluso, pp.nome AS nomePreso,
       v.idVisitante, pv.nome AS nomeVisitante, a.grauParentesco,
       v.idGuarda, pg.nome AS nomeGuarda
FROM Prisao.Visita AS v
JOIN Prisao.Preso AS p ON p.idPessoa = v.idPreso
JOIN Prisao.Pessoa AS pp ON pp.idPessoa = v.idPreso
JOIN Prisao.Pessoa AS pv ON pv.idPessoa = v.idVisitante
JOIN Prisao.Pessoa AS pg ON pg.idPessoa = v.idGuarda
JOIN Prisao.Autorizacao AS a
    ON a.idPreso = v.idPreso AND a.idVisitante = v.idVisitante;
GO

-- O fim é exclusivo: [inicio, fim). Um turno 22:00-06:00 termina no dia seguinte.
CREATE OR ALTER VIEW Prisao.vw_Turnos AS
SELECT idTurno, data, horaInicio, horaFim,
       DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME), horaInicio),
               CAST(data AS DATETIME2(0))) AS inicio,
       DATEADD(DAY, CASE WHEN horaFim < horaInicio THEN 1 ELSE 0 END,
           DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00:00' AS TIME), horaFim),
                   CAST(data AS DATETIME2(0)))) AS fim
FROM Prisao.Turno;
GO

CREATE OR ALTER VIEW Prisao.vw_GuardasDestacados AS
SELECT d.idGuarda, pe.nome AS nomeGuarda, f.numFuncionario, g.patente,
       d.idBloco, b.nome AS nomeBloco, d.idTurno,
       t.data, t.horaInicio, t.horaFim, t.inicio, t.fim
FROM Prisao.Destacamento AS d
JOIN Prisao.Guarda AS g ON g.idPessoa = d.idGuarda
JOIN Prisao.Funcionario AS f ON f.idPessoa = g.idPessoa
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = g.idPessoa
JOIN Prisao.Bloco AS b ON b.idBloco = d.idBloco
JOIN Prisao.vw_Turnos AS t ON t.idTurno = d.idTurno;
GO

-- Uma linha por crime. Não somar penaMeses nesta view: a pena repete-se.
CREATE OR ALTER VIEW Prisao.vw_Condenacoes AS
SELECT c.idCondenacao, c.numProcesso, c.tribunal, c.dataSentenca, c.penaMeses,
       c.idPreso, p.numRecluso, pe.nome AS nomePreso,
       cr.codCrime, cr.designacao AS crime, cr.artigoCP
FROM Prisao.Condenacao AS c
JOIN Prisao.Preso AS p ON p.idPessoa = c.idPreso
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa
LEFT JOIN Prisao.Condenacao_Crime AS cc ON cc.idCondenacao = c.idCondenacao
LEFT JOIN Prisao.Crime AS cr ON cr.codCrime = cc.codCrime;
GO
