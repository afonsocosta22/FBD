/* =====================================================================
   FBD - Guião 9 - Problema 9.2  (tabela mytemp)

   Corre-se num SQL Server local (DBCC DROPCLEANBUFFERS precisa de sysadmin).
   Usamos a tempdb, como no exemplo da tabela Frag dos slides (BD9, slide 43).
   Correr bloco a bloco, por ordem, e apontar o tempo que aparece em
   "Milliseconds used" e os valores de fragmentação.

   Atenção: cada inserção de 50000 linhas pode demorar alguns minutos, por causa do
   DBCC DROPCLEANBUFFERS dentro do ciclo.
   ===================================================================== */

USE tempdb;
GO

-- Inserção de 50000 registos com o código do guião (rid aleatório: alíneas b, c).
-- Fica numa SP só para não repetir o código em cada alínea.
CREATE OR ALTER PROCEDURE dbo.InserirMytemp
AS
BEGIN
    -- Record the Start Time
    DECLARE @start_time DATETIME, @end_time DATETIME;
    SET @start_time = GETDATE();
    PRINT @start_time
    -- Generate random records
    DECLARE @val as int = 1;
    DECLARE @nelem as int = 50000;
    SET nocount ON
    WHILE @val <= @nelem
    BEGIN
        DBCC DROPCLEANBUFFERS; -- need to be sysadmin
        INSERT mytemp (rid, at1, at2, at3, lixo)
        SELECT cast((RAND()*@nelem*40000) as int), cast((RAND()*@nelem) as int),
               cast((RAND()*@nelem) as int), cast((RAND()*@nelem) as int),
               'lixo...lixo...lixo...lixo...lixo...lixo...lixo...lixo...lixo';
        SET @val = @val + 1;
    END
    PRINT 'Inserted ' + str(@nelem) + ' total records'
    -- Duration of Insertion Process
    SET @end_time = GETDATE();
    PRINT 'Milliseconds used: ' + CONVERT(VARCHAR(20), DATEDIFF(MILLISECOND, @start_time, @end_time));
END;
GO

-- Mesmo código, mas sem indicar o rid, porque passa a ser IDENTITY (alíneas d, e).
CREATE OR ALTER PROCEDURE dbo.InserirMytempIdentity
AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME;
    SET @start_time = GETDATE();
    PRINT @start_time
    DECLARE @val as int = 1;
    DECLARE @nelem as int = 50000;
    SET nocount ON
    WHILE @val <= @nelem
    BEGIN
        DBCC DROPCLEANBUFFERS; -- need to be sysadmin
        INSERT mytemp (at1, at2, at3, lixo)
        SELECT cast((RAND()*@nelem) as int), cast((RAND()*@nelem) as int),
               cast((RAND()*@nelem) as int),
               'lixo...lixo...lixo...lixo...lixo...lixo...lixo...lixo...lixo';
        SET @val = @val + 1;
    END
    PRINT 'Inserted ' + str(@nelem) + ' total records'
    SET @end_time = GETDATE();
    PRINT 'Milliseconds used: ' + CONVERT(VARCHAR(20), DATEDIFF(MILLISECOND, @start_time, @end_time));
END;
GO

-- Fragmentação e ocupação das páginas dos índices de mytemp (como no slide 43 do BD9).
-- A linha com index_level = 0 é a das folhas, que é a que interessa.
CREATE OR ALTER PROCEDURE dbo.FragmentacaoMytemp
AS
    SELECT index_id, index_type_desc, index_level,
           avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
    FROM sys.dm_db_index_physical_stats(DB_ID('tempdb'), OBJECT_ID('mytemp'), NULL, NULL, 'DETAILED')
    ORDER BY index_id, index_level;
GO


/* ---------- a) rid como chave primária do tipo Clustered Index ---------- */
DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid  BIGINT /*IDENTITY (1, 1)*/ NOT NULL,
    at1  INT NULL,
    at2  INT NULL,
    at3  INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
GO


/* ---------- b) tempo de inserção + fragmentação ---------- */
-- Como o rid é aleatório, pode aparecer uma ou outra vez "Violation of PRIMARY KEY"
-- (dois números aleatórios iguais). Esse INSERT falha e o ciclo continua: não faz mal.
EXEC dbo.InserirMytemp;
EXEC dbo.FragmentacaoMytemp;
GO


/* ---------- c) fillfactor 65, 80 e 90 ---------- */
-- Para cada valor: recriar a tabela com esse fillfactor, inserir e ver a fragmentação.
DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid BIGINT NOT NULL, at1 INT NULL, at2 INT NULL, at3 INT NULL, lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid) WITH (FILLFACTOR = 65)
);
EXEC dbo.InserirMytemp;
EXEC dbo.FragmentacaoMytemp;
GO

DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid BIGINT NOT NULL, at1 INT NULL, at2 INT NULL, at3 INT NULL, lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid) WITH (FILLFACTOR = 80)
);
EXEC dbo.InserirMytemp;
EXEC dbo.FragmentacaoMytemp;
GO

DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid BIGINT NOT NULL, at1 INT NULL, at2 INT NULL, at3 INT NULL, lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid) WITH (FILLFACTOR = 90)
);
EXEC dbo.InserirMytemp;
EXEC dbo.FragmentacaoMytemp;
GO


/* ---------- d) rid passa a IDENTITY ---------- */
-- O SQL Server não deixa transformar uma coluna existente em IDENTITY com ALTER COLUMN,
-- por isso a tabela é criada outra vez.
DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid  BIGINT IDENTITY (1, 1) NOT NULL,
    at1  INT NULL,
    at2  INT NULL,
    at3  INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
EXEC dbo.InserirMytempIdentity;
EXEC dbo.FragmentacaoMytemp;
GO


/* ---------- e) um índice para cada atributo ---------- */
-- Mesma tabela da alínea d), mas agora com um índice em cada atributo (o rid já tem o da PK).
-- Comparar o tempo com o da alínea d), que é a mesma inserção sem estes índices.
DROP TABLE IF EXISTS mytemp;
CREATE TABLE mytemp (
    rid  BIGINT IDENTITY (1, 1) NOT NULL,
    at1  INT NULL,
    at2  INT NULL,
    at3  INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
CREATE INDEX IX_mytemp_at1  ON mytemp (at1);
CREATE INDEX IX_mytemp_at2  ON mytemp (at2);
CREATE INDEX IX_mytemp_at3  ON mytemp (at3);
CREATE INDEX IX_mytemp_lixo ON mytemp (lixo);
EXEC dbo.InserirMytempIdentity;
EXEC dbo.FragmentacaoMytemp;
GO


-- Limpeza no fim
DROP TABLE IF EXISTS mytemp;
DROP PROCEDURE IF EXISTS dbo.InserirMytemp, dbo.InserirMytempIdentity, dbo.FragmentacaoMytemp;
GO
