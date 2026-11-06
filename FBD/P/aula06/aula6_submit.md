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
SELECT DISTINCT pub_name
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
SELECT DISTINCT title, stor_name
FROM titles AS t JOIN sales AS s ON t.title_id = s.title_id JOIN stores AS st ON s.stor_id = st.stor_id
WHERE stor_name LIKE 'Bookbeat'
```

### *k)* Nome de autores que tenham publicações de tipos diferentes; 

```
SELECT au_fname, au_lname, COUNT(DISTINCT[type]) AS tipos
FROM authors AS a JOIN titleauthor as ta ON a.au_id = ta.au_id JOIN titles AS t ON ta.title_id = t.title_id
GROUP BY au_lname, au_fname HAVING COUNT(DISTINCT[type])>1
```

### *l)* Para os títulos, obter o preço médio e o número total de vendas agrupado por tipo (type) e editora (pub_id);

```
SELECT [type], pub_id, AVG(price) AS preco_medio, SUM(ytd_sales) AS quantidade
FROM titles 
GROUP BY [type], pub_id;
```

### *m)* Obter o(s) tipo(s) de título(s) para o(s) qual(is) o máximo de dinheiro “à cabeça” (advance) é uma vez e meia superior à média do grupo (tipo);

```
SELECT [type]
FROM titles
GROUP BY [type]
HAVING MAX(advance) > 1.5 * AVG(advance);
```

### *n)* Obter, para cada título, nome dos autores e valor arrecadado por estes com a sua venda;

```
SELECT t.title, a.au_fname, a.au_lname,
       (t.price * t.ytd_sales * t.royalty / 100.0)
       * (ta.royaltyper / 100.0) AS valor_autor
FROM titles AS t JOIN titleauthor AS ta ON t.title_id = ta.title_id JOIN authors AS a ON ta.au_id = a.au_id;
```

### *o)* Obter uma lista que incluía o número de vendas de um título (ytd_sales), o seu nome, a faturação total, o valor da faturação relativa aos autores e o valor da faturação relativa à editora;

```
SELECT title, ytd_sales,
       price * ytd_sales AS faturacao_total,
       price * ytd_sales * royalty / 100.0 AS faturacao_autores,
       price * ytd_sales * (1 - royalty / 100.0) AS faturacao_editora
FROM titles;
```

### *p)* Obter uma lista que incluía o número de vendas de um título (ytd_sales), o seu nome, o nome de cada autor, o valor da faturação de cada autor e o valor da faturação relativa à editora;

```
SELECT t.ytd_sales, t.title,
       a.au_fname, a.au_lname,
       t.price * t.ytd_sales * t.royalty / 100.0
       * ta.royaltyper / 100.0 AS faturacao_autor,
       t.price * t.ytd_sales
       * (1 - t.royalty / 100.0) AS faturacao_editora
FROM titles AS t
JOIN titleauthor AS ta ON t.title_id = ta.title_id
JOIN authors AS a ON ta.au_id = a.au_id;
```

### *q)* Lista de lojas que venderam pelo menos um exemplar de todos os livros;

```
SELECT st.stor_name
FROM stores AS st
WHERE NOT EXISTS (
    SELECT 1
    FROM titles AS t
    WHERE NOT EXISTS (
        SELECT 1
        FROM sales AS s
        WHERE s.stor_id = st.stor_id
          AND s.title_id = t.title_id
          AND s.qty >= 1
    )
);
```

### *r)* Lista de lojas que venderam mais livros do que a média de todas as lojas;

```
SELECT st.stor_name, SUM(s.qty) AS total_vendido
FROM stores AS st
JOIN sales AS s ON st.stor_id = s.stor_id
GROUP BY st.stor_id, st.stor_name
HAVING SUM(s.qty) >
(
    SELECT AVG(CAST(total AS FLOAT))
    FROM (
        SELECT st2.stor_id, COALESCE(SUM(s2.qty), 0) AS total
        FROM stores AS st2
        LEFT JOIN sales AS s2 ON st2.stor_id = s2.stor_id
        GROUP BY st2.stor_id
    ) AS vendas_lojas
);
```

### *s)* Nome dos títulos que nunca foram vendidos na loja “Bookbeat”;

```
SELECT t.title
FROM titles AS t
WHERE NOT EXISTS (
    SELECT 1
    FROM sales AS s
    JOIN stores AS st ON s.stor_id = st.stor_id
    WHERE s.title_id = t.title_id
      AND st.stor_name = 'Bookbeat'
);
```

### *t)* Para cada editora, a lista de todas as lojas que nunca venderam títulos dessa editora; 

```
SELECT p.pub_name, st.stor_name
FROM publishers AS p
CROSS JOIN stores AS st
WHERE NOT EXISTS (
    SELECT 1
    FROM titles AS t
    JOIN sales AS s ON t.title_id = s.title_id
    WHERE t.pub_id = p.pub_id
      AND s.stor_id = st.stor_id
);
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
SELECT p.numUtente, p.nome
FROM Prescricao.Paciente AS p
LEFT JOIN Prescricao.Prescricao AS pr ON p.numUtente = pr.numUtente
WHERE pr.numPresc IS NULL;
```

##### *b)* 

```
SELECT m.especialidade, COUNT(pr.numPresc) AS num_prescricoes
FROM Prescricao.Medico AS m
JOIN Prescricao.Prescricao AS pr ON m.numSNS = pr.numMedico
GROUP BY m.especialidade;
```


##### *c)* 

```
SELECT farmacia, COUNT(numPresc) AS num_prescricoes
FROM Prescricao.Prescricao
WHERE farmacia IS NOT NULL
GROUP BY farmacia;
```


##### *d)* 

```
SELECT f.nome
FROM Prescricao.Farmaco AS f
WHERE f.numRegFarm = 906
  AND f.nome NOT IN (SELECT nomeFarmaco
                     FROM Prescricao.Presc_farmaco
                     WHERE numRegFarm = 906);
```

##### *e)* 

```
SELECT pr.farmacia, fc.nome AS farmaceutica, COUNT(*) AS num_farmacos
FROM Prescricao.Prescricao AS pr
JOIN Prescricao.Presc_farmaco AS pf ON pr.numPresc = pf.numPresc
JOIN Prescricao.Farmaceutica AS fc ON pf.numRegFarm = fc.numReg
WHERE pr.farmacia IS NOT NULL
GROUP BY pr.farmacia, fc.nome;
```

##### *f)* 

```
SELECT p.numUtente, p.nome
FROM Prescricao.Paciente AS p
JOIN Prescricao.Prescricao AS pr ON p.numUtente = pr.numUtente
GROUP BY p.numUtente, p.nome
HAVING COUNT(DISTINCT pr.numMedico) > 1;
```
