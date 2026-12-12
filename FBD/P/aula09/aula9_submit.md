# BD: Guião 9

## 9.1. Complete a seguinte tabela.

| # | Query | Rows | Cost | Pag. Reads | Time (ms) | Index used | Index Op. | Discussion |
| :--- | :--- | ---: | ---: | ---: | ---: | :--- | :--- | :--- |
| 1 | SELECT * FROM Production.WorkOrder | 72591 | 0.488021 | 530 | 496 | PK_WorkOrder_WorkOrderID | Clustered Index Scan | Como queremos todos os registos, o SQL Server percorre o índice clusterizado por completo. |
| 2 | SELECT * FROM Production.WorkOrder WHERE WorkOrderID = 1234 | 1 | 0.0032833 | 2 | 34 | PK_WorkOrder_WorkOrderID | Clustered Index Seek | A pesquisa pela chave primária permite encontrar diretamente um registo, lendo apenas duas páginas e com um custo muito inferior ao da experiência 1. |
| 3.1 | SELECT * FROM Production.WorkOrder WHERE WorkOrderID BETWEEN 10000 AND 10010 | 11 | 0.0032976 | 2 | 49 | PK_WorkOrder_WorkOrderID | Clustered Index Seek | O índice permite localizar o início do intervalo e ler os registos seguintes. Como o intervalo é pequeno, bastam duas páginas. |
| 3.2 | SELECT * FROM Production.WorkOrder WHERE WorkOrderID BETWEEN 1 AND 72591 | 72591 | 0.488021 | 530 | 486 | PK_WorkOrder_WorkOrderID | Clustered Index Seek | Embora o operador seja um Seek, o intervalo cobre a tabela inteira, por isso foram lidas as mesmas 530 páginas da experiência 1, num tempo semelhante (486 ms contra 496 ms) e com o mesmo custo estimado. Um Seek só é vantajoso quando o intervalo é pequeno. |
| 4 | SELECT * FROM Production.WorkOrder WHERE StartDate = '2007-06-25' | 55 | 0.522864 | 530 | 120 | PK_WorkOrder_WorkOrderID | Clustered Index Scan + Filter | Como não existe um índice em StartDate, a consulta lê tantas páginas como a experiência 1, apesar de devolver apenas 55 registos. O filtro acrescenta custo ao plano. |
| 5 | SELECT * FROM Production.WorkOrder WHERE ProductID = 757 | 9 | 0.0368744 | 20 | 40 | IX_WorkOrder_ProductID + PK_WorkOrder_WorkOrderID | Index Seek + Key Lookup (Nested Loops) | O índice em ProductID encontra os 9 registos, mas não tem todas as colunas do SELECT *, por isso cada registo obriga a uma pesquisa (Key Lookup) no índice clustered. As 20 páginas lidas correspondem a 2 do Index Seek mais 2 por cada um dos 9 Key Lookups. Mesmo assim, o custo (0.0369) e as leituras ficam muito abaixo das 530 páginas e do custo de 0.488 de um Scan. |
| 6.1 | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 757 | 9 | 0.0032944 | 2 | 0 | IX_WorkOrder_ProductID_Covered | Index Seek | O índice contém StartDate e a chave clusterizada WorkOrderID, permitindo responder à consulta sem uma pesquisa adicional na tabela. As leituras baixaram de 20 para 2; o tempo registado foi 0 ms à resolução da medição. |
| 6.2 | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 | 1105 | 0.0059894 | 6 | 64 | IX_WorkOrder_ProductID_Covered | Index Seek | O índice cobre todas as colunas pedidas, sem necessidade de Key Lookup. Como este produto tem mais registos do que o da experiência 6.1, são lidas mais páginas (6 em vez de 2). |
| 6.3 | SELECT WorkOrderID FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04' | 1 | 0.0059894 | 6 | 1 | IX_WorkOrder_ProductID_Covered | Index Seek (predicado residual em StartDate) | A data está incluída no índice, mas não faz parte da sua chave. A pesquisa por ProductID continua a ler 6 páginas e verifica a data nos registos encontrados, devolvendo apenas 1. O custo estimado é igual ao da experiência 6.2. |
| 7 | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04' | 1 | 0.0167608 | 5 | 23 | IX_WorkOrder_ProductID + IX_WorkOrder_StartDate | Index Seek (x2) + Merge Join | Com dois índices separados, o SQL Server faz um Seek em cada um (Scan count 2) e junta os resultados com um Merge Join pelo WorkOrderID. Isto é possível porque o WorkOrderID está nas folhas dos dois índices e, para um valor fixo da chave, as entradas já vêm ordenadas por ele. Assim não precisa de ir à tabela, mas lê 5 páginas em vez de 2 e o custo estimado é cerca de 5 vezes o do índice composto da experiência 8. |
| 8 | SELECT WorkOrderID, StartDate FROM Production.WorkOrder WHERE ProductID = 945 AND StartDate = '2006-01-04' | 1 | 0.0032831 | 2 | 0 | IX_WorkOrder_ProductID_StartDate | Index Seek | O índice composto permite pesquisar diretamente pelas duas condições, e contém toda a informação pedida. Em relação à experiência 7, as leituras baixaram de 5 para 2 e o custo estimado diminuiu. |

## 9.2.

### a)

```sql
CREATE TABLE mytemp (
    rid BIGINT NOT NULL,
    at1 INT NULL,
    at2 INT NULL,
    at3 INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
```

### b)

Código de inserção do guião disponível na SP `dbo.InserirMytemp`, no ficheiro `aula9_2.sql`.

```sql
SELECT index_id, index_type_desc, index_level,
       avg_fragmentation_in_percent, avg_page_space_used_in_percent, page_count
FROM sys.dm_db_index_physical_stats(DB_ID('tempdb'), OBJECT_ID('mytemp'), NULL, NULL, 'DETAILED');
```

- Tempo de inserção: 26580 ms
- Fragmentação do índice (folhas): 99,04%
- Ocupação das páginas (folhas): 69,19%
- Número de páginas: 830

Os valores de rid são gerados aleatoriamente, o que provoca divisões de páginas durante as inserções. Obtivemos uma fragmentação muito elevada e uma ocupação das páginas de cerca de 69%.

### c)

A tabela é criada novamente para cada fillfactor:

```sql
CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid) WITH (FILLFACTOR = 65)
-- Repetir com 80 e 90.
```

| Fillfactor | Tempo (ms) | Fragmentação (%) | Ocupação das páginas (%) | Páginas |
| ---: | ---: | ---: | ---: | ---: |
| 65 | 27316 | 99,52 | 68,53 | 838 |
| 80 | 26634 | 99,27 | 70,21 | 818 |
| 90 | 26447 | 98,82 | 68,04 | 844 |

O fillfactor de 90 apresentou o menor tempo de inserção e o de 80 apresentou a maior ocupação das páginas. As diferenças nos tempos foram pequenas e a fragmentação continuou elevada em todos os casos. Como criámos os índices sobre tabelas vazias, o fillfactor não reservou espaço nas páginas que ainda não existiam. A inserção aleatória de rid continuou a provocar divisões de páginas.

### d)

O SQL Server não permite adicionar a propriedade IDENTITY a uma coluna existente através de ALTER COLUMN. Por isso, recriamos a tabela:

```sql
CREATE TABLE mytemp (
    rid BIGINT IDENTITY (1, 1) NOT NULL,
    at1 INT NULL,
    at2 INT NULL,
    at3 INT NULL,
    lixo VARCHAR(100) NULL,
    CONSTRAINT PK_mytemp PRIMARY KEY CLUSTERED (rid)
);
```

O código de inserção deixa de indicar o rid (`dbo.InserirMytempIdentity`).

- Tempo de inserção: 26407 ms
- Fragmentação: 0,35%
- Ocupação das páginas: 99,89%
- Número de páginas: 575

Com IDENTITY, os valores de rid passaram a ser sequenciais, o que reduziu a fragmentação de 99,04% para 0,35%. A ocupação das páginas aumentou de 69,19% para 99,89% e o número de páginas diminuiu de 830 para 575. O tempo de inserção manteve-se semelhante ao da alínea b).

### e)

```sql
CREATE INDEX IX_mytemp_at1 ON mytemp (at1);
CREATE INDEX IX_mytemp_at2 ON mytemp (at2);
CREATE INDEX IX_mytemp_at3 ON mytemp (at3);
CREATE INDEX IX_mytemp_lixo ON mytemp (lixo);
```

- Tempo sem índices adicionais (alínea d): 26407 ms
- Tempo com todos os índices: 28160 ms
- Diferença: 1753 ms (6,64%)

| Índice | Tipo | Fragmentação (%) | Ocupação das páginas (%) | Páginas |
| :--- | :--- | ---: | ---: | ---: |
| PK_mytemp | Clustered | 0,52 | 99,89 | 575 |
| IX_mytemp_at1 | Nonclustered | 98,57 | 79,40 | 140 |
| IX_mytemp_at2 | Nonclustered | 99,25 | 83,58 | 133 |
| IX_mytemp_at3 | Nonclustered | 99,24 | 84,86 | 131 |
| IX_mytemp_lixo | Nonclustered | 2,26 | 99,12 | 486 |

Ao criarmos os quatro índices adicionais, o tempo de inserção aumentou cerca de 6,64%, pois o SQL Server tem de atualizar os índices sempre que é inserido um registo. Os índices de at1, at2 e at3 apresentaram uma fragmentação elevada devido à inserção de valores aleatórios. O índice de lixo apresentou pouca fragmentação, o que é coerente com a utilização de um valor constante e de uma chave clusterizada sequencial. Concluímos que os índices podem melhorar as pesquisas, mas também têm custos de manutenção e armazenamento, pelo que devemos criar apenas os que são úteis para as consultas.

## 9.3.

O SQL Server cria índices para as restrições PRIMARY KEY e UNIQUE, mas não cria automaticamente índices para as FOREIGN KEY. Assim, criamos índices onde os existentes não são suficientes para as consultas pretendidas.

**i.** Funcionário com determinado Ssn: a chave primária de Employee (Ssn) já possui um índice.

**ii.** Funcionários com determinado primeiro e último nome:

```sql
CREATE INDEX IX_Employee_Nome ON Company.Employee (Fname, Lname);
```

**iii.** Funcionários de determinado departamento: Dno é uma chave estrangeira sem índice automático.

```sql
CREATE INDEX IX_Employee_Dno ON Company.Employee (Dno);
```

**iv.** Funcionários de determinado projeto: a chave primária de Works_on é (Essn, Pno). Como Pno é a segunda coluna, criamos um índice que permite pesquisar diretamente pelo projeto.

```sql
CREATE INDEX IX_Works_on_Pno ON Company.Works_on (Pno);
```

**v.** Dependentes de determinado funcionário: a chave primária de Dependent é (Essn, Dependent_name). Como Essn é a primeira coluna, o índice existente já permite a pesquisa.

**vi.** Projetos de determinado departamento: Dnum é uma chave estrangeira sem índice automático.

```sql
CREATE INDEX IX_Project_Dnum ON Company.Project (Dnum);
```

As tabelas Department e Dept_locations não necessitam de índices adicionais para estas consultas.
