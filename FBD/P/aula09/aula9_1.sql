/* =====================================================================
   FBD - Guião 9 - Problema 9.1
   Tabela Production.WorkOrder da AdventureWorks2012

   ANTES DE COMEÇAR
   1. Anexar a BD (no SSMS): botão direito em "Databases" > "Attach..." > "Add..."
      e escolher Aula8_Material\AdventureWorks2012_Database\AdventureWorks2012_Data.mdf
      (se der "Access is denied", copia o .mdf e o .ldf para a pasta DATA do SQL Server,
      por exemplo C:\Program Files\Microsoft SQL Server\MSSQL16.SQLEXPRESS\MSSQL\DATA,
      e anexa a partir daí).
   2. Ligar o plano de execução real: menu Query > "Include Actual Execution Plan" (Ctrl+M).
   3. Correr UMA experiência de cada vez: selecionar o bloco e carregar em F5.

   ONDE LER CADA COLUNA DA TABELA
   - Rows ........ separador Messages: "(N rows affected)"
   - Cost ........ separador Execution plan: rato em cima do SELECT -> "Estimated Subtree Cost"
   - Pag. Reads .. separador Messages: "logical reads" da tabela WorkOrder
                   (ou a coluna Reads no SQL Server Profiler)
   - Time (ms) ... separador Messages: "elapsed time" do SELECT
                   (ou a coluna Duration no SQL Server Profiler)
   - Index used e Index Op. ... no plano: o nome do índice e o operador
                   (Clustered Index Scan, Clustered Index Seek, Index Seek, Key Lookup, ...)

   Nota: DBCC FREEPROCCACHE e DBCC DROPCLEANBUFFERS limpam a cache para cada
   medição começar "a frio". Precisam de permissões de sysadmin (SQL Server local).
   ===================================================================== */

USE AdventureWorks2012;
GO
SET STATISTICS IO ON;    -- mostra as páginas lidas
SET STATISTICS TIME ON;  -- mostra o tempo
GO

-- (Opcional) confirmar o intervalo de datas da tabela. Na AdventureWorks2012 as datas
-- vão de 2005 a 2008, por isso usamos as datas do template ('2007-06-25' e '2006-01-04').
-- SELECT MIN(StartDate), MAX(StartDate), COUNT(*) FROM Production.WorkOrder;

-- Estado inicial: só o índice da PK (clustered em WorkOrderID).
-- A AdventureWorks já traz um índice em ProductID; tiramo-lo para as experiências 1 a 4
-- e voltamos a criá-lo na experiência 5.
DROP INDEX IF EXISTS IX_WorkOrder_ProductID ON Production.WorkOrder;
GO


-- #1  Index: WorkOrderID (PK)
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder;
GO

-- #2  Index: WorkOrderID (PK)
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder WHERE WorkOrderID = 1234;
GO

-- #3.1  Index: WorkOrderID (PK)
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder WHERE WorkOrderID BETWEEN 10000 AND 10010;
GO

-- #3.2  Index: WorkOrderID (PK)
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder WHERE WorkOrderID BETWEEN 1 AND 72591;
GO

-- #4  Index: WorkOrderID (PK)  (não há índice em StartDate)
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder WHERE StartDate = '2007-06-25';
GO


-- #5  Index: ProductID
CREATE INDEX IX_WorkOrder_ProductID ON Production.WorkOrder (ProductID);
GO
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT * FROM Production.WorkOrder WHERE ProductID = 757;
GO


-- #6  Index: ProductID Covered (StartDate)
--     INCLUDE guarda o StartDate nas folhas do índice, sem fazer parte da chave.
DROP INDEX IX_WorkOrder_ProductID ON Production.WorkOrder;
CREATE INDEX IX_WorkOrder_ProductID_Covered ON Production.WorkOrder (ProductID) INCLUDE (StartDate);
GO

-- #6.1
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 757;
GO

-- #6.2
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945;
GO

-- #6.3
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT WorkOrderID FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04';
GO


-- #7  Index: ProductID and StartDate (dois índices separados)
DROP INDEX IX_WorkOrder_ProductID_Covered ON Production.WorkOrder;
CREATE INDEX IX_WorkOrder_ProductID ON Production.WorkOrder (ProductID);
CREATE INDEX IX_WorkOrder_StartDate ON Production.WorkOrder (StartDate);
GO
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04';
GO


-- #8  Index: Composite (ProductID, StartDate)
DROP INDEX IX_WorkOrder_ProductID ON Production.WorkOrder;
DROP INDEX IX_WorkOrder_StartDate ON Production.WorkOrder;
CREATE INDEX IX_WorkOrder_ProductID_StartDate ON Production.WorkOrder (ProductID, StartDate);
GO
DBCC FREEPROCCACHE;
DBCC DROPCLEANBUFFERS;
SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04';
GO


-- No fim: deixar a tabela como estava (só o índice original em ProductID).
DROP INDEX IX_WorkOrder_ProductID_StartDate ON Production.WorkOrder;
CREATE INDEX IX_WorkOrder_ProductID ON Production.WorkOrder (ProductID);
GO
