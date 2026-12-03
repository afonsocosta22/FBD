/* Consultas de demonstração: só leitura. Executar depois das views.
   Cada GO separa uma consulta. Trocar os parâmetros locais para pesquisar. */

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

-- Q03: Histórico de ocupações (dataFim inclui o último dia na cela).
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

-- Q07: Visitas num intervalo [inicio, fim), incluindo todas as horas do dia 9.
DECLARE @inicio DATETIME2(0) = '2026-11-08T00:00:00';
DECLARE @fim DATETIME2(0) = '2026-11-10T00:00:00';
SELECT dataHora, duracaoMin, numRecluso, nomePreso, nomeVisitante, nomeGuarda
FROM Prisao.vw_Visitas
WHERE dataHora >= @inicio AND dataHora < @fim
ORDER BY dataHora, idVisita;
GO

-- Q08: Guardas em serviço num instante, incluindo turnos noturnos.
DECLARE @instante DATETIME2(0) = '2026-11-08T10:30:00';
SELECT nomeGuarda, patente, nomeBloco, inicio, fim
FROM Prisao.vw_GuardasDestacados
WHERE @instante >= inicio AND @instante < fim
ORDER BY nomeBloco, nomeGuarda;
GO

-- Q09: Lotação por bloco. Agregar primeiro por cela evita duplicar capacidades.
SELECT b.idBloco, b.nome, COUNT(l.numCela) AS totalCelas,
       COALESCE(SUM(CONVERT(INT, l.capacidade)), 0) AS capacidadeTotal,
       COALESCE(SUM(l.ocupantes), 0) AS totalPresos,
       COALESCE(SUM(l.lugaresLivres), 0) AS lugaresLivres
FROM Prisao.Bloco AS b
LEFT JOIN Prisao.vw_LotacaoCelas AS l ON l.idBloco = b.idBloco
GROUP BY b.idBloco, b.nome
ORDER BY b.nome;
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

-- Q13: Resumo das penas registadas, sem duplicação por crime.
-- A soma é estatística; não representa um cálculo jurídico de libertação.
SELECT p.numRecluso, p.nome, COUNT(c.idCondenacao) AS numeroCondenacoes,
       COALESCE(SUM(CONVERT(INT, c.penaMeses)), 0) AS somaPenasRegistadasMeses
FROM Prisao.vw_Presos AS p
LEFT JOIN Prisao.Condenacao AS c ON c.idPreso = p.idPreso
GROUP BY p.idPreso, p.numRecluso, p.nome
ORDER BY p.numRecluso;
GO

-- Q14: Diagnóstico de participações obrigatórias.
-- As procedures criam estas relações na mesma transação.
-- Inserções manuais incompletas no SSMS podem ser detetadas aqui.
SELECT p.idPessoa AS idPreso, p.numRecluso
FROM Prisao.Preso AS p
WHERE NOT EXISTS (
    SELECT 1 FROM Prisao.Ocupacao AS o WHERE o.idPreso = p.idPessoa AND o.dataFim IS NULL
);
SELECT c.idCondenacao, c.numProcesso
FROM Prisao.Condenacao AS c
WHERE NOT EXISTS (
    SELECT 1 FROM Prisao.Condenacao_Crime AS cc WHERE cc.idCondenacao = c.idCondenacao
);
SELECT pe.idPessoa, pe.nome
FROM Prisao.Pessoa AS pe
WHERE NOT EXISTS (SELECT 1 FROM Prisao.Preso AS p WHERE p.idPessoa = pe.idPessoa)
  AND NOT EXISTS (SELECT 1 FROM Prisao.Visitante AS v WHERE v.idPessoa = pe.idPessoa)
  AND NOT EXISTS (SELECT 1 FROM Prisao.Funcionario AS f WHERE f.idPessoa = pe.idPessoa);
GO

-- Q15: Auditoria de dados existentes antes de instalar os triggers.
-- Cada resultado deve estar vazio. CREATE TRIGGER não verifica dados antigos.
SELECT pe.idPessoa, pe.nome
FROM Prisao.Pessoa AS pe
LEFT JOIN Prisao.Preso AS p ON p.idPessoa = pe.idPessoa
LEFT JOIN Prisao.Visitante AS v ON v.idPessoa = pe.idPessoa
LEFT JOIN Prisao.Funcionario AS f ON f.idPessoa = pe.idPessoa
WHERE CASE WHEN p.idPessoa IS NULL THEN 0 ELSE 1 END
    + CASE WHEN v.idPessoa IS NULL THEN 0 ELSE 1 END
    + CASE WHEN f.idPessoa IS NULL THEN 0 ELSE 1 END > 1;

SELECT a.idPreso, a.dataInicio AS inicio1, b.dataInicio AS inicio2
FROM Prisao.Ocupacao AS a
JOIN Prisao.Ocupacao AS b ON b.idPreso = a.idPreso AND a.dataInicio < b.dataInicio
WHERE b.dataInicio <= COALESCE(a.dataFim, CONVERT(DATE, '99991231', 112));

SELECT DISTINCT c.idBloco, c.numero, inicio.dataInicio, c.capacidade, lotacao.total
FROM Prisao.Cela AS c
JOIN Prisao.Ocupacao AS inicio ON inicio.idBloco = c.idBloco AND inicio.numCela = c.numero
CROSS APPLY (
    SELECT COUNT_BIG(*) AS total FROM Prisao.Ocupacao AS o
    WHERE o.idBloco = c.idBloco AND o.numCela = c.numero
      AND o.dataInicio <= inicio.dataInicio
      AND (o.dataFim IS NULL OR o.dataFim >= inicio.dataInicio)
) AS lotacao
WHERE lotacao.total > c.capacidade;

SELECT v.idVisita, v.dataHora, a.dataAutorizacao
FROM Prisao.Visita AS v
JOIN Prisao.Autorizacao AS a ON a.idPreso = v.idPreso AND a.idVisitante = v.idVisitante
WHERE v.dataHora < CAST(a.dataAutorizacao AS DATETIME2(0));

SELECT a.idGuarda, a.idTurno AS turno1, b.idTurno AS turno2
FROM Prisao.vw_GuardasDestacados AS a
JOIN Prisao.vw_GuardasDestacados AS b ON b.idGuarda = a.idGuarda AND a.idTurno < b.idTurno
WHERE a.inicio < b.fim AND b.inicio < a.fim;

SELECT idPreso, dataInicio, dataFim
FROM Prisao.Ocupacao
WHERE dataInicio > CAST(GETDATE() AS DATE) OR dataFim > CAST(GETDATE() AS DATE);
GO
