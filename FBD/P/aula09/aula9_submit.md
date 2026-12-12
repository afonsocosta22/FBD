# BD: Guião 9


## ​9.1. Complete a seguinte tabela.
Complete the following table.

| #    | Query                                                                                                      | Rows  | Cost  | Pag. Reads | Time (ms) | Index used | Index Op.            | Discussion |
| :--- | :--------------------------------------------------------------------------------------------------------- | :---- | :---- | :--------- | :-------- | :--------- | :------------------- | :--------- |
| 1    | SELECT * from Production.WorkOrder                                                                         | 72591 | 0.484 | 531        | 1171      | …          | Clustered Index Scan |            |
| 2    | SELECT * from Production.WorkOrder where WorkOrderID=1234                                                  |       |       |            |           |            |                      |            |
| 3.1  | SELECT * FROM Production.WorkOrder WHERE WorkOrderID between 10000 and 10010                               |       |       |            |           |            |                      |            |
| 3.2  | SELECT * FROM Production.WorkOrder WHERE WorkOrderID between 1 and 72591                                   |       |       |            |           |            |                      |            |
| 4    | SELECT * FROM Production.WorkOrder WHERE StartDate = '2007-06-25'                                          |       |       |            |           |            |                      |            |
| 5    | SELECT * FROM Production.WorkOrder WHERE ProductID = 757                                                   |       |       |            |           |            |                      |            |
| 6.1  | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 757                              |       |       |            |           |            |                      |            |
| 6.2  | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945                              |       |       |            |           |            |                      |            |
| 6.3  | SELECT WorkOrderID FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04'            |       |       |            |           |            |                      |            |
| 7    | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04' |       |       |            |           |            |                      |            |
| 8    | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04' |       |       |            |           |            |                      |            |

## ​9.2.

### a)

```
CREATE TABLE mytemp (
    rid  BIGINT /*IDENTITY (1, 1)*/ NOT NULL,
    at1  INT NULL,
    at2  INT NULL,
    at3  INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
```

### b)

```
Código de inserção do guião (em aula9_2.sql está dentro da SP dbo.InserirMytemp).

Fragmentação e ocupação das páginas:
SELECT index_id, index_type_desc, index_level,
       avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
FROM sys.dm_db_index_physical_stats(DB_ID('tempdb'), OBJECT_ID('mytemp'), NULL, NULL, 'DETAILED');

Tempo de inserção: (preencher) ms
Fragmentação do índice (folhas): (preencher) %
Ocupação das páginas (folhas): (preencher) %
```

### c)

```
A tabela é criada outra vez para cada fillfactor:
CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid) WITH (FILLFACTOR = 65)   -- e depois 80 e 90

| Fillfactor | Tempo (ms)  | Fragmentação (%) | Ocupação das páginas (%) |
| 65         | (preencher) | (preencher)      | (preencher)              |
| 80         | (preencher) | (preencher)      | (preencher)              |
| 90         | (preencher) | (preencher)      | (preencher)              |
```

### d)

```
O SQL Server não permite transformar uma coluna existente em IDENTITY com ALTER COLUMN,
por isso a tabela é recriada:
CREATE TABLE mytemp (
    rid  BIGINT IDENTITY (1, 1) NOT NULL,
    at1  INT NULL,
    at2  INT NULL,
    at3  INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
O código de inserção deixa de indicar o rid:
INSERT mytemp (at1, at2, at3, lixo) SELECT ...

Tempo de inserção: (preencher) ms
Fragmentação: (preencher) %   Ocupação das páginas: (preencher) %
```

### e)

```
CREATE INDEX IX_mytemp_at1  ON mytemp (at1);
CREATE INDEX IX_mytemp_at2  ON mytemp (at2);
CREATE INDEX IX_mytemp_at3  ON mytemp (at3);
CREATE INDEX IX_mytemp_lixo ON mytemp (lixo);

Tempo sem índices (alínea d): (preencher) ms
Tempo com todos os índices: (preencher) ms
```

## ​9.3.

```
O SQL Server já cria um índice para cada PRIMARY KEY (clustered, por defeito) e para
cada UNIQUE, mas não cria índices para as FOREIGN KEY. Por isso só criamos índices
onde os que já existem não ajudam.

i.   Funcionário com determinado Ssn: a PK de Employee (Ssn) já é um índice clustered.

ii.  Funcionário(s) com determinado primeiro e último nome:
     CREATE INDEX IX_Employee_Nome ON Company.Employee (Fname, Lname);

iii. Funcionários de determinado departamento (Dno é FK, não tem índice automático):
     CREATE INDEX IX_Employee_Dno ON Company.Employee (Dno);

iv.  Funcionários de determinado projeto: a PK de Works_on é (Essn, Pno) e, como Pno
     é a 2.ª coluna, não ajuda a pesquisar só por Pno.
     CREATE INDEX IX_Works_on_Pno ON Company.Works_on (Pno);
     As folhas deste índice também guardam a chave do clustered (Essn, Pno),
     por isso devolvem logo o Essn sem ir à tabela.

v.   Dependentes de determinado funcionário: a PK de Dependent é (Essn, Dependent_name)
     e Essn é a 1.ª coluna, por isso a PK já serve.

vi.  Projetos de determinado departamento (Dnum é FK, não tem índice automático):
     CREATE INDEX IX_Project_Dnum ON Company.Project (Dnum);

Department e Dept_locations não precisam de mais índices: Dnumber é PK, Dname é UNIQUE
e a PK de Dept_locations começa por Dnumber.
```
