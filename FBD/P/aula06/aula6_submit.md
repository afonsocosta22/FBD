# BD: Guião 6

## Problema 6.1

### *a)* Todos os tuplos da tabela autores (authors);

```
SELECT *
FROM authors;
```

### *b)* O primeiro nome, o último nome e o telefone dos autores;

```
SELECT au_fname, au_lname, phone
FROM authors
```

### *c)* Consulta definida em b) mas ordenada pelo primeiro nome (ascendente) e depois o último nome (ascendente); 

```
SELECT au_fname, au_lname, phone
FROM authors
ORDER BY au_fname ASC, au_lname ASC;

```

### *d)* Consulta definida em c) mas renomeando os atributos para (first_name, last_name, telephone); 

```
SELECT au_fname as first_name, au_lname as last_name , phone as telephone
FROM authors
ORDER BY first_name ASC, last_name ASC;


```

### *e)* Consulta definida em d) mas só os autores da Califórnia (CA) cujo último nome é diferente de ‘Ringer’; 

```
SELECT au_fname AS first_name, au_lname AS last_name , phone AS telephone
FROM authors 
WHERE state LIKE 'CA' AND au_lname NOT LIKE 'Ringer'
ORDER BY first_name ASC, last_name ASC;

```

### *f)* Todas as editoras (publishers) que tenham ‘Bo’ em qualquer parte do nome; 

```
SELECT *
FROM publishers
WHERE pub_name LIKE '%Bo%'
```

### *g)* Nome das editoras que têm pelo menos uma publicação do tipo ‘Business’; 

```
SELECT pub_name
FROM publishers AS p JOIN titles AS t ON p.pub_id = t.pub_id
WHERE type LIKE 'Business';
```

### *h)* Número total de vendas de cada editora; 

```
SELECT pub_name, SUM(qty) AS quantidade
FROM publishers AS p JOIN titles AS t ON p.pub_id = t.pub_id JOIN sales AS s ON t.title_id = s.title_id
GROUP BY pub_name
```

### *i)* Número total de vendas de cada editora agrupado por título; 

```
SELECT pub_name, title, SUM(qty) AS quantidade
FROM publishers AS p JOIN titles AS t ON p.pub_id = t.pub_id JOIN sales AS s ON t.title_id = s.title_id
GROUP BY title, pub_name
```

### *j)* Nome dos títulos vendidos pela loja ‘Bookbeat’; 

```
SELECT title, stor_name
FROM titles AS t JOIN sales AS s ON t.title_id = s.title_id JOIN stores AS st ON s.stor_id = st.stor_id
WHERE stor_name LIKE 'Bookbeat'
```

### *k)* Nome de autores que tenham publicações de tipos diferentes; 

```
SELECT au_fname, au_lname, COUNT([type]) AS tipos
FROM authors AS a JOIN titleauthor as ta ON a.au_id = ta.au_id JOIN titles AS t ON ta.title_id = t.title_id
GROUP BY au_lname, au_fname HAVING COUNT(DISTINCT[type])>1
```

### *l)* Para os títulos, obter o preço médio e o número total de vendas agrupado por tipo (type) e editora (pub_id);

```
... Write here your answer ...
```

### *m)* Obter o(s) tipo(s) de título(s) para o(s) qual(is) o máximo de dinheiro “à cabeça” (advance) é uma vez e meia superior à média do grupo (tipo);

```
... Write here your answer ...
```

### *n)* Obter, para cada título, nome dos autores e valor arrecadado por estes com a sua venda;

```
... Write here your answer ...
```

### *o)* Obter uma lista que incluía o número de vendas de um título (ytd_sales), o seu nome, a faturação total, o valor da faturação relativa aos autores e o valor da faturação relativa à editora;

```
... Write here your answer ...
```

### *p)* Obter uma lista que incluía o número de vendas de um título (ytd_sales), o seu nome, o nome de cada autor, o valor da faturação de cada autor e o valor da faturação relativa à editora;

```
... Write here your answer ...
```

### *q)* Lista de lojas que venderam pelo menos um exemplar de todos os livros;

```
... Write here your answer ...
```

### *r)* Lista de lojas que venderam mais livros do que a média de todas as lojas;

```
... Write here your answer ...
```

### *s)* Nome dos títulos que nunca foram vendidos na loja “Bookbeat”;

```
... Write here your answer ...
```

### *t)* Para cada editora, a lista de todas as lojas que nunca venderam títulos dessa editora; 

```
... Write here your answer ...
```

## Problema 6.2

### ​5.1

#### a) SQL DDL Script
 
[a) SQL DDL File](ex_6_2_1_ddl.sql "SQLFileQuestion")

#### b) Data Insertion Script

[b) SQL Data Insertion File](ex_6_2_1_data.sql "SQLFileQuestion")

#### c) Queries

##### *a)*

```
SELECT p.Pname, e.Ssn, e.Fname, e.Minit, e.Lname
FROM Company.Project AS p
JOIN Company.Works_on AS w ON p.Pnumber = w.Pno
JOIN Company.Employee AS e ON w.Essn = e.Ssn;
```

##### *b)* 

```
SELECT e.Fname, e.Minit, e.Lname
FROM Company.Employee AS e
JOIN Company.Employee AS s ON e.Super_ssn = s.Ssn
WHERE s.Fname = 'Carlos' AND s.Minit = 'D' AND s.Lname = 'Gomes';
```

##### *c)* 

```
SELECT p.Pname, SUM(w.Hours) AS total_horas
FROM Company.Project AS p
JOIN Company.Works_on AS w ON p.Pnumber = w.Pno
GROUP BY p.Pname;
```

##### *d)* 

```
SELECT e.Fname, e.Minit, e.Lname
FROM Company.Employee AS e
JOIN Company.Works_on AS w ON e.Ssn = w.Essn
JOIN Company.Project AS p ON w.Pno = p.Pnumber
WHERE e.Dno = 3 AND w.Hours > 20 AND p.Pname = 'Aveiro Digital';
```

##### *e)* 

```
SELECT e.Fname, e.Minit, e.Lname
FROM Company.Employee AS e
LEFT JOIN Company.Works_on AS w ON e.Ssn = w.Essn
WHERE w.Essn IS NULL;
```

##### *f)* 

```
SELECT d.Dname, AVG(e.Salary) AS salario_medio
FROM Company.Department AS d
JOIN Company.Employee AS e ON d.Dnumber = e.Dno
WHERE e.Sex = 'F'
GROUP BY d.Dname;
```

##### *g)* 

```
SELECT e.Ssn, e.Fname, e.Minit, e.Lname
FROM Company.Employee AS e
JOIN Company.Dependent AS dp ON e.Ssn = dp.Essn
GROUP BY e.Ssn, e.Fname, e.Minit, e.Lname
HAVING COUNT(*) > 2;
```

##### *h)* 

```
SELECT e.Fname, e.Minit, e.Lname
FROM Company.Department AS d
JOIN Company.Employee AS e ON d.Mgr_ssn = e.Ssn
LEFT JOIN Company.Dependent AS dp ON e.Ssn = dp.Essn
WHERE dp.Essn IS NULL;
```

##### *i)* 

```
SELECT DISTINCT e.Fname, e.Minit, e.Lname, e.Address
FROM Company.Employee AS e
JOIN Company.Works_on AS w ON e.Ssn = w.Essn
JOIN Company.Project AS p ON w.Pno = p.Pnumber
WHERE p.Plocation = 'Aveiro'
  AND e.Dno NOT IN (SELECT Dnumber
                    FROM Company.Dept_locations
                    WHERE Dlocation = 'Aveiro');
```

### 5.2

#### a) SQL DDL Script
 
[a) SQL DDL File](ex_6_2_2_ddl.sql "SQLFileQuestion")

#### b) Data Insertion Script

[b) SQL Data Insertion File](ex_6_2_2_data.sql "SQLFileQuestion")

#### c) Queries

##### *a)*

```
SELECT f.nif, f.nome
FROM GestStock.Fornecedor AS f
LEFT JOIN GestStock.Encomenda AS e ON f.nif = e.fornecedor
WHERE e.numero IS NULL;
```

##### *b)* 

```
SELECT p.codigo, p.nome, AVG(CAST(i.unidades AS DECIMAL(10,2))) AS media_unidades
FROM GestStock.Item AS i
JOIN GestStock.Produto AS p ON i.codProd = p.codigo
GROUP BY p.codigo, p.nome;
```


##### *c)* 

```
SELECT AVG(CAST(t.n_produtos AS DECIMAL(10,2))) AS media_produtos
FROM (SELECT numEnc, COUNT(codProd) AS n_produtos
      FROM GestStock.Item
      GROUP BY numEnc) AS t;
```


##### *d)* 

```
SELECT f.nif, f.nome AS fornecedor, p.codigo, p.nome AS produto, SUM(i.unidades) AS quantidade
FROM GestStock.Fornecedor AS f
JOIN GestStock.Encomenda AS e ON f.nif = e.fornecedor
JOIN GestStock.Item AS i ON e.numero = i.numEnc
JOIN GestStock.Produto AS p ON i.codProd = p.codigo
GROUP BY f.nif, f.nome, p.codigo, p.nome;
```

### 5.3

#### a) SQL DDL Script
 
[a) SQL DDL File](ex_6_2_3_ddl.sql "SQLFileQuestion")

#### b) Data Insertion Script

[b) SQL Data Insertion File](ex_6_2_3_data.sql "SQLFileQuestion")

#### c) Queries

##### *a)*

```
... Write here your answer ...
```

##### *b)* 

```
... Write here your answer ...
```


##### *c)* 

```
... Write here your answer ...
```


##### *d)* 

```
... Write here your answer ...
```

##### *e)* 

```
... Write here your answer ...
```

##### *f)* 

```
... Write here your answer ...
```
