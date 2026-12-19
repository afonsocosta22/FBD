
-- Q01: Todos os presos, com os dados pessoais e o estado.
SELECT idPreso, numRecluso, nome, NIF, estado, nivelPerigosidade
FROM Prisao.vw_Presos
ORDER BY nome;
GO

-- Q02: Cela atual de um preso; LEFT JOIN também mostra quem ficou sem cela.
DECLARE @numRecluso VARCHAR(10) = 'R001';
SELECT p.numRecluso, p.nome, o.nomeBloco, o.numCela, o.dataInicio
FROM Prisao.vw_Presos AS p
LEFT JOIN Prisao.vw_OcupacoesAtuais AS o ON o.idPreso = p.idPreso
WHERE p.numRecluso = @numRecluso;
GO

-- Q03: Histórico de celas de um preso (dataFim NULL = cela atual).
DECLARE @numRecluso VARCHAR(10) = 'R001';
SELECT p.numRecluso, pe.nome, b.nome AS bloco, o.numCela, o.dataInicio, o.dataFim
FROM Prisao.Ocupacao AS o
JOIN Prisao.Preso AS p ON p.idPessoa = o.idPreso
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa
JOIN Prisao.Bloco AS b ON b.idBloco = o.idBloco
WHERE p.numRecluso = @numRecluso
ORDER BY o.dataInicio;
GO

-- Q04: Celas com vagas, incluindo celas vazias.
SELECT nomeBloco, numCela, tipo, nivelSeguranca, capacidade, ocupantes, lugaresLivres
FROM Prisao.vw_CelasDisponiveis
ORDER BY nomeBloco, numCela;
GO

-- Q05: Condenações e crimes de um preso.
DECLARE @numRecluso VARCHAR(10) = 'R001';
SELECT numProcesso, tribunal, dataSentenca, penaMeses, codCrime, crime, artigoCP
FROM Prisao.vw_Condenacoes
WHERE numRecluso = @numRecluso
ORDER BY dataSentenca, idCondenacao, codCrime;
GO

-- Q06: Visitantes autorizados de um preso.
DECLARE @numRecluso VARCHAR(10) = 'R001';
SELECT v.idPessoa AS idVisitante, pe.nome, a.grauParentesco, a.dataAutorizacao
FROM Prisao.Autorizacao AS a
JOIN Prisao.Preso AS p ON p.idPessoa = a.idPreso
JOIN Prisao.Visitante AS v ON v.idPessoa = a.idVisitante
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = v.idPessoa
WHERE p.numRecluso = @numRecluso
ORDER BY pe.nome;
GO

-- Q07: Visitas entre duas datas (dias 8 e 9 de novembro).
SELECT dataHora, duracaoMin, numRecluso, nomePreso, nomeVisitante, nomeGuarda
FROM Prisao.vw_Visitas
WHERE dataHora >= '2026-11-08' AND dataHora < '2026-11-10'
ORDER BY dataHora;
GO

-- Q08: O "motim": que guardas estavam de serviço num dia/hora (todos os blocos).
SELECT * FROM Prisao.fn_GuardasEmServico('2026-11-08', '10:30', NULL);

-- O mesmo sem a UDF, para se perceber o que ela faz:
SELECT pe.nome AS nomeGuarda, b.nome AS bloco, t.data, t.horaInicio, t.horaFim
FROM Prisao.Destacamento AS d
JOIN Prisao.Turno AS t ON t.idTurno = d.idTurno
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = d.idGuarda
JOIN Prisao.Bloco AS b ON b.idBloco = d.idBloco
WHERE t.data = '2026-11-08' AND '10:30' >= t.horaInicio AND '10:30' < t.horaFim;
GO

-- Q09: Lotação por bloco (soma as linhas da view de lotação por cela).
SELECT nomeBloco, COUNT(*) AS totalCelas,
       SUM(capacidade) AS capacidadeTotal,
       SUM(ocupantes) AS totalPresos,
       SUM(lugaresLivres) AS lugaresLivres
FROM Prisao.vw_LotacaoCelas
GROUP BY nomeBloco
ORDER BY nomeBloco;
GO

-- Q10: Presos que nunca receberam visitas (NOT EXISTS).
SELECT p.numRecluso, p.nome
FROM Prisao.vw_Presos AS p
WHERE NOT EXISTS (SELECT 1 FROM Prisao.Visita AS v WHERE v.idPreso = p.idPreso)
ORDER BY p.nome;
GO

-- Q11: Visitantes que fizeram pelo menos duas visitas (GROUP BY / HAVING).
SELECT pe.nome, COUNT(*) AS numeroVisitas
FROM Prisao.Visita AS v
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = v.idVisitante
GROUP BY v.idVisitante, pe.nome
HAVING COUNT(*) >= 2
ORDER BY numeroVisitas DESC, pe.nome;
GO

-- Q12: Quantidade de condenações por crime, incluindo crimes nunca associados.
SELECT cr.codCrime, cr.designacao, COUNT(cc.idCondenacao) AS numeroCondenacoes
FROM Prisao.Crime AS cr
LEFT JOIN Prisao.Condenacao_Crime AS cc ON cc.codCrime = cr.codCrime
GROUP BY cr.codCrime, cr.designacao
ORDER BY numeroCondenacoes DESC, cr.codCrime;
GO

-- Q13: Total de meses de pena por preso (LEFT JOIN para os preventivos aparecerem com 0).
SELECT p.numRecluso, p.nome, COUNT(c.idCondenacao) AS numeroCondenacoes,
       COALESCE(SUM(c.penaMeses), 0) AS somaPenasRegistadasMeses
FROM Prisao.vw_Presos AS p
LEFT JOIN Prisao.Condenacao AS c ON c.idPreso = p.idPreso
GROUP BY p.idPreso, p.numRecluso, p.nome
ORDER BY p.numRecluso;
GO

-- Q14: Papel de cada pessoa (especialização disjunta: cada uma tem só um).
SELECT pe.idPessoa, pe.nome,
       CASE WHEN p.idPessoa IS NOT NULL THEN 'Preso'
            WHEN v.idPessoa IS NOT NULL THEN 'Visitante'
            WHEN g.idPessoa IS NOT NULL THEN 'Guarda'
            WHEN f.idPessoa IS NOT NULL THEN 'Funcionário'
       END AS papel
FROM Prisao.Pessoa AS pe
LEFT JOIN Prisao.Preso AS p ON p.idPessoa = pe.idPessoa
LEFT JOIN Prisao.Visitante AS v ON v.idPessoa = pe.idPessoa
LEFT JOIN Prisao.Funcionario AS f ON f.idPessoa = pe.idPessoa
LEFT JOIN Prisao.Guarda AS g ON g.idPessoa = pe.idPessoa
ORDER BY pe.idPessoa;
GO
-- Q15: Presos com mais visitas do que a média (a média também conta os presos sem visitas).
WITH VisitasPorPreso AS (
    SELECT p.idPessoa, p.numRecluso, COUNT(v.idVisita) AS totalVisitas
    FROM Prisao.Preso AS p
    LEFT JOIN Prisao.Visita AS v ON v.idPreso = p.idPessoa
    GROUP BY p.idPessoa, p.numRecluso
)
SELECT vp.numRecluso, pe.nome, vp.totalVisitas
FROM VisitasPorPreso AS vp
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = vp.idPessoa
WHERE vp.totalVisitas > (
    SELECT AVG(CAST(totalVisitas AS DECIMAL(18, 4))) FROM VisitasPorPreso
)
ORDER BY vp.totalVisitas DESC, vp.numRecluso;
GO

-- Q16: Autorizações que ainda não têm nenhuma visita registada (NOT EXISTS).
SELECT p.numRecluso, preso.nome AS preso, visitante.nome AS visitante,
       a.grauParentesco, a.dataAutorizacao
FROM Prisao.Autorizacao AS a
JOIN Prisao.Preso AS p ON p.idPessoa = a.idPreso
JOIN Prisao.Pessoa AS preso ON preso.idPessoa = p.idPessoa
JOIN Prisao.Pessoa AS visitante ON visitante.idPessoa = a.idVisitante
WHERE NOT EXISTS (
    SELECT 1 FROM Prisao.Visita AS v
    WHERE v.idPreso = a.idPreso AND v.idVisitante = a.idVisitante
)
ORDER BY a.dataAutorizacao, p.numRecluso, visitante.nome;
GO

-- Q17: Lotação por bloco numa data escolhida.
-- Conta primeiro os presos de cada cela e só depois soma por bloco,
-- para a capacidade de cada cela contar uma só vez.
DECLARE @data DATE = '2026-11-08';
WITH Lotacao AS (
    SELECT c.idBloco, c.numero, c.capacidade, COUNT(o.idPreso) AS ocupantes
    FROM Prisao.Cela AS c
    LEFT JOIN Prisao.Ocupacao AS o ON o.idBloco = c.idBloco AND o.numCela = c.numero
        AND o.dataInicio <= @data AND (o.dataFim IS NULL OR o.dataFim >= @data)
    GROUP BY c.idBloco, c.numero, c.capacidade
)
SELECT @data AS data, b.nome AS bloco, COUNT(*) AS celas,
       SUM(l.capacidade) AS capacidade, SUM(l.ocupantes) AS ocupantes,
       SUM(l.capacidade) - SUM(l.ocupantes) AS vagas,
       CAST(100.0 * SUM(l.ocupantes) / NULLIF(SUM(l.capacidade), 0) AS DECIMAL(6, 2)) AS percentagemOcupacao
FROM Lotacao AS l
JOIN Prisao.Bloco AS b ON b.idBloco = l.idBloco
GROUP BY b.idBloco, b.nome
ORDER BY percentagemOcupacao DESC, b.nome;
GO

-- Q18: Blocos com ocupação atual acima da média dos blocos.
WITH LotacaoBlocos AS (
    SELECT nomeBloco,
           SUM(capacidade) AS capacidadeTotal,
           SUM(ocupantes) AS totalPresos,
           100.0 * SUM(ocupantes) / SUM(capacidade) AS percentagemOcupacao
    FROM Prisao.vw_LotacaoCelas
    GROUP BY nomeBloco
)
SELECT *
FROM LotacaoBlocos
WHERE percentagemOcupacao > (
    SELECT AVG(percentagemOcupacao)
    FROM LotacaoBlocos
)
ORDER BY percentagemOcupacao DESC;
GO
