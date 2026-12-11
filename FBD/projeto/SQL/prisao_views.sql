/* Views: consultas guardadas que a interface (Windows Forms) usa nas listagens.
   Correr depois do DDL. CREATE OR ALTER deixa voltar a correr o ficheiro. */

-- Presos com os dados pessoais (junta a superclasse Pessoa com a subclasse Preso)
CREATE OR ALTER VIEW Prisao.vw_Presos AS
SELECT p.idPessoa AS idPreso, p.numRecluso, pe.NIF, pe.nome,
       pe.dataNascimento, pe.rua, pe.codPostal, pe.localidade,
       p.estado, p.nivelPerigosidade
FROM Prisao.Preso AS p
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa;
GO

-- Cela atual de cada preso (dataFim NULL = ainda lá está)
CREATE OR ALTER VIEW Prisao.vw_OcupacoesAtuais AS
SELECT o.idPreso, p.numRecluso, pe.nome AS nomePreso,
       o.idBloco, b.nome AS nomeBloco, o.numCela, o.dataInicio
FROM Prisao.Ocupacao AS o
JOIN Prisao.Preso AS p ON p.idPessoa = o.idPreso
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa
JOIN Prisao.Bloco AS b ON b.idBloco = o.idBloco
WHERE o.dataFim IS NULL;
GO

-- Lotação de cada cela. LEFT JOIN para as celas vazias também aparecerem (com 0).
CREATE OR ALTER VIEW Prisao.vw_LotacaoCelas AS
SELECT c.idBloco, b.nome AS nomeBloco, c.numero AS numCela,
       c.tipo, b.nivelSeguranca, c.capacidade,
       COUNT(o.idPreso) AS ocupantes,
       c.capacidade - COUNT(o.idPreso) AS lugaresLivres
FROM Prisao.Cela AS c
JOIN Prisao.Bloco AS b ON b.idBloco = c.idBloco
LEFT JOIN Prisao.Ocupacao AS o
    ON o.idBloco = c.idBloco AND o.numCela = c.numero AND o.dataFim IS NULL
GROUP BY c.idBloco, b.nome, c.numero, c.tipo, b.nivelSeguranca, c.capacidade;
GO

-- Só as celas com lugar livre (para escolher a cela ao registar/transferir um preso)
CREATE OR ALTER VIEW Prisao.vw_CelasDisponiveis AS
SELECT *
FROM Prisao.vw_LotacaoCelas
WHERE lugaresLivres > 0;
GO

-- Visitas com os nomes do preso, do visitante e do guarda que supervisionou
CREATE OR ALTER VIEW Prisao.vw_Visitas AS
SELECT v.idVisita, v.dataHora, v.duracaoMin,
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

-- Que guarda esteve em que bloco em cada turno (a relação ternária "destacado em")
CREATE OR ALTER VIEW Prisao.vw_GuardasDestacados AS
SELECT d.idGuarda, pe.nome AS nomeGuarda, g.patente,
       d.idBloco, b.nome AS nomeBloco,
       d.idTurno, t.data, t.horaInicio, t.horaFim
FROM Prisao.Destacamento AS d
JOIN Prisao.Guarda AS g ON g.idPessoa = d.idGuarda
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = d.idGuarda
JOIN Prisao.Bloco AS b ON b.idBloco = d.idBloco
JOIN Prisao.Turno AS t ON t.idTurno = d.idTurno;
GO

-- Condenações com os crimes: uma linha por crime.
-- Cuidado: não somar penaMeses aqui, porque a pena repete-se em cada crime.
CREATE OR ALTER VIEW Prisao.vw_Condenacoes AS
SELECT c.idCondenacao, c.numProcesso, c.tribunal, c.dataSentenca, c.penaMeses,
       c.idPreso, p.numRecluso, pe.nome AS nomePreso,
       cr.codCrime, cr.designacao AS crime, cr.artigoCP
FROM Prisao.Condenacao AS c
JOIN Prisao.Preso AS p ON p.idPessoa = c.idPreso
JOIN Prisao.Pessoa AS pe ON pe.idPessoa = p.idPessoa
JOIN Prisao.Condenacao_Crime AS cc ON cc.idCondenacao = c.idCondenacao
JOIN Prisao.Crime AS cr ON cr.codCrime = cc.codCrime;
GO
