

-- 1) Ocupação de cada cela.
DROP INDEX IF EXISTS IX_Ocupacao_Cela ON Prisao.Ocupacao;
CREATE INDEX IX_Ocupacao_Cela ON Prisao.Ocupacao (idBloco, numCela, dataFim);

-- 2) Visitas de um preso.
DROP INDEX IF EXISTS IX_Visita_Preso ON Prisao.Visita;
CREATE INDEX IX_Visita_Preso ON Prisao.Visita (idPreso);

-- 3) Condenações de um preso.
DROP INDEX IF EXISTS IX_Condenacao_Preso ON Prisao.Condenacao;
CREATE INDEX IX_Condenacao_Preso ON Prisao.Condenacao (idPreso);

-- 4) Guardas destacados num turno (a consulta do motim).
DROP INDEX IF EXISTS IX_Destacamento_Turno ON Prisao.Destacamento;
CREATE INDEX IX_Destacamento_Turno ON Prisao.Destacamento (idTurno);
GO

/* Índices que não criámos, porque já existem:
   - Pessoa.NIF e Preso.numRecluso (pesquisa de presos na aplicação): têm UNIQUE.
   - Turno.data (consulta do motim): o UNIQUE (data, horaInicio) começa pela data.
   - Autorizacao por preso: a PK (idPreso, idVisitante) começa pelo idPreso.
   - Destacamento por guarda (trigger TR_TurnosSobrepostos): a PK começa pelo idGuarda.
   - Ocupacao por preso (cela atual, histórico): a PK (idPreso, dataInicio) e o
     UNIQUE (idPreso, dataFim) começam pelo idPreso. */
