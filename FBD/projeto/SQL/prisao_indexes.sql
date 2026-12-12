/* Índices (BD9). Correr depois do DDL: o DDL apaga as tabelas e, com elas, os índices.
   Pode correr-se outra vez sem problema (cada índice é apagado antes de ser criado).

   O SQL Server já cria um índice para cada PRIMARY KEY (clustered) e para cada UNIQUE,
   mas NÃO para as FOREIGN KEY. Por isso só criamos índices nas FKs que as views,
   a UDF, os triggers e as procedures pesquisam muitas vezes.

   Os índices nonclustered guardam também a chave do índice clustered (a PK) nas folhas,
   por isso as consultas que só precisam da PK nem chegam a ir à tabela. */

-- 1) Ocupação de cada cela.
--    Usado pela UDF fn_LugaresLivres, que corre no trigger TR_CapacidadeCela em cada
--    INSERT/UPDATE de Ocupacao, e pela view vw_LotacaoCelas.
--    A PK de Ocupacao é (idPreso, dataInicio), que não ajuda a pesquisar por cela.
--    O dataFim faz parte da chave para encontrar logo as ocupações atuais (dataFim IS NULL).
DROP INDEX IF EXISTS IX_Ocupacao_Cela ON Prisao.Ocupacao;
CREATE INDEX IX_Ocupacao_Cela ON Prisao.Ocupacao (idBloco, numCela, dataFim);

-- 2) Visitas de um preso.
--    Usado na consulta dos presos sem visitas (Q10), na procedure RemoverPreso e na
--    view vw_Visitas. A PK de Visita é o idVisita.
DROP INDEX IF EXISTS IX_Visita_Preso ON Prisao.Visita;
CREATE INDEX IX_Visita_Preso ON Prisao.Visita (idPreso);

-- 3) Condenações de um preso.
--    Usado nas consultas Q05 e Q13, na view vw_Condenacoes e na procedure RemoverPreso.
--    A PK de Condenacao é o idCondenacao.
DROP INDEX IF EXISTS IX_Condenacao_Preso ON Prisao.Condenacao;
CREATE INDEX IX_Condenacao_Preso ON Prisao.Condenacao (idPreso);

-- 4) Guardas destacados num turno (a consulta do motim).
--    A UDF fn_GuardasEmServico procura pelo turno. A PK de Destacamento é
--    (idGuarda, idTurno) e, como o idTurno é a 2.ª coluna, não ajuda a pesquisar só pelo turno.
DROP INDEX IF EXISTS IX_Destacamento_Turno ON Prisao.Destacamento;
CREATE INDEX IX_Destacamento_Turno ON Prisao.Destacamento (idTurno);
GO

/* Índices que NÃO criámos, porque já existem:
   - Pessoa.NIF e Preso.numRecluso (pesquisa de presos na aplicação): têm UNIQUE.
   - Turno.data (consulta do motim): o UNIQUE (data, horaInicio) começa pela data.
   - Autorizacao por preso: a PK (idPreso, idVisitante) começa pelo idPreso.
   - Destacamento por guarda (trigger TR_TurnosSobrepostos): a PK começa pelo idGuarda.
   - Ocupacao por preso (cela atual, histórico): a PK (idPreso, dataInicio) e o
     UNIQUE (idPreso, dataFim) começam pelo idPreso. */
