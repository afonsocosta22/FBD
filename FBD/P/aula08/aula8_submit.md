# BD: Guião 8


## ​8.1
 
### *a)*

```
CREATE OR ALTER PROCEDURE Company.removeEmployee
    @ssn INT
AS
BEGIN
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    DELETE FROM Company.works_on
    WHERE Essn = @ssn;

    DELETE FROM Company.dependent
    WHERE Essn = @ssn;

    UPDATE Company.employee
    SET Super_ssn = NULL
    WHERE Super_ssn = @ssn;

    UPDATE Company.department
    SET Mgr_ssn = NULL
    WHERE Mgr_ssn = @ssn;

    DELETE FROM Company.employee
    WHERE Ssn = @ssn
    ;
    
    COMMIT;
END;
Para além de eliminar o funcionário, os seus dependentes e os projetos em que trabalha, temos também de ter em conta que este pode ser supervisor de outros funcionários ou gestor de um departamento. Por isso, devemos remover ou atualizar essas referências antes de eliminar o funcionário, de forma a não violar as chaves estrangeiras. Utilizamos também uma transação para garantir que, caso ocorra algum erro, não sejam feitas alterações parciais na base de dados.
```

### *b)* 

```
CREATE OR ALTER PROCEDURE Company.managers
AS
BEGIN
    SELECT Fname, Lname, Ssn, Dname, Mgr_start_date
    FROM Company.employee
    JOIN Company.department ON Ssn = Mgr_ssn;

    SELECT TOP 1 Mgr_ssn,
        DATEDIFF(YEAR, Mgr_start_date, GETDATE()) AS Anos
    FROM Company.department
    WHERE Mgr_ssn IS NOT NULL
    ORDER BY Mgr_start_date;
END;
GO
```

### *c)* 

```
CREATE OR ALTER TRIGGER Company.checkManager
ON Company.department
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT Mgr_ssn
        FROM Company.department
        WHERE Mgr_ssn IS NOT NULL
        GROUP BY Mgr_ssn
        HAVING COUNT(*) > 1
    )
    BEGIN
        RAISERROR('Um funcionario nao pode gerir dois departamentos', 16, 1);
        ROLLBACK TRANSACTION;
    END;
END;
GO
```

### *d)* 

```
CREATE OR ALTER TRIGGER Company.checkSalary
ON Company.employee
AFTER INSERT, UPDATE
AS
BEGIN
    UPDATE E
    SET Salary = M.Salary - 1
    FROM Company.employee E
    JOIN Company.department D ON E.Dno = D.Dnumber
    JOIN Company.employee M ON D.Mgr_ssn = M.Ssn
    WHERE E.Salary > M.Salary;
END;
GO
```

### *e)* 

```
CREATE OR ALTER FUNCTION Company.employeeProjects(@ssn INT)
RETURNS TABLE
AS
RETURN
(
    SELECT Pname, Plocation
    FROM Company.project
    JOIN Company.works_on ON Pnumber = Pno
    WHERE Essn = @ssn
);
GO
```

### *f)* 

```
CREATE OR ALTER FUNCTION Company.employeeDeptHighAverage(@dno INT)
RETURNS TABLE
AS
RETURN
(
    SELECT *
    FROM Company.employee
    WHERE Dno = @dno
    AND Salary > (
        SELECT AVG(Salary)
        FROM Company.employee
        WHERE Dno = @dno
    )
);
GO
```

### *g)* 

```
CREATE FUNCTION Company.departmentProjects(@dno INT)
RETURNS @result TABLE
(
    Pname       VARCHAR(15),
    Pnumber     INT,
    Plocation   VARCHAR(15),
    Dnum        INT,
    Budget      DECIMAL(18,2),
    TotalBudget DECIMAL(18,2)
)
AS
BEGIN
    DECLARE @pname VARCHAR(15), @pnumber INT, @plocation VARCHAR(15);
    DECLARE @budget DECIMAL(18,2);
    DECLARE @total DECIMAL(18,2) = 0;

    DECLARE C CURSOR LOCAL FAST_FORWARD
    FOR SELECT Pname, Pnumber, Plocation, SUM(Salary * Hours / 40)
        FROM Company.project
             LEFT OUTER JOIN Company.works_on ON Pnumber = Pno
             LEFT OUTER JOIN Company.employee ON Essn = Ssn
        WHERE Dnum = @dno
        GROUP BY Pname, Pnumber, Plocation
        ORDER BY Pnumber;

    OPEN C;
    FETCH C INTO @pname, @pnumber, @plocation, @budget;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @budget IS NULL
            SET @budget = 0;   -- projeto sem ninguém a trabalhar

        SET @total += @budget;

        INSERT INTO @result
        VALUES (@pname, @pnumber, @plocation, @dno, @budget, @total);

        FETCH C INTO @pname, @pnumber, @plocation, @budget;
    END;

    CLOSE C;
    DEALLOCATE C;
    RETURN;
END;
GO

SELECT * FROM Company.departmentProjects(3);
```

### *h)* 

```
After Delete
CREATE OR ALTER TRIGGER Company.departmentDeletedAfter
ON Company.department
AFTER DELETE
AS
BEGIN
    IF (EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES
        WHERE TABLE_SCHEMA = 'Company'
        AND TABLE_NAME = 'department_deleted'))
    BEGIN
        INSERT INTO Company.department_deleted
        SELECT * FROM deleted;
    END
    ELSE
    BEGIN
        SELECT TOP 0 * INTO Company.department_deleted
        FROM Company.department;

        INSERT INTO Company.department_deleted
        SELECT * FROM deleted;
    END;
END;
GO
Instead of Delete
CREATE OR ALTER TRIGGER Company.departmentDeletedInstead
ON Company.department
INSTEAD OF DELETE
AS
BEGIN
    IF (EXISTS (SELECT * FROM INFORMATION_SCHEMA.TABLES
        WHERE TABLE_SCHEMA = 'Company'
        AND TABLE_NAME = 'department_deleted'))
    BEGIN
        INSERT INTO Company.department_deleted
        SELECT * FROM deleted;
    END
    ELSE
    BEGIN
        SELECT TOP 0 * INTO Company.department_deleted
        FROM Company.department;

        INSERT INTO Company.department_deleted
        SELECT * FROM deleted;
    END;

    DELETE FROM Company.department
    WHERE Dnumber IN (SELECT Dnumber FROM deleted);
END;
GO
O trigger After Delete é executado depois de o departamento ser eliminado, sendo mais simples de implementar, pois apenas precisamos de guardar os dados eliminados na nova tabela. No entanto, se ocorrer algum erro na eliminação devido às restrições da base de dados, o trigger não chega a ser executado. Já o trigger Instead of Delete é executado em vez da operação de eliminação, o que nos permite ter um maior controlo sobre o que acontece antes de eliminar o departamento. A sua desvantagem é que temos de realizar manualmente a operação DELETE dentro do próprio trigger, tornando a sua implementação um pouco mais complexa.
```

### *i)* 

```
Tanto as Stored Procedures como as UDFs permitem reutilizar código, evitando que tenhamos de escrever as mesmas instruções várias vezes e facilitando a manutenção da base de dados.
As Stored Procedures permitem realizar várias operações, como inserir, atualizar, eliminar e consultar dados. Podem também utilizar transações e são executadas através do comando EXEC.
As UDFs são utilizadas principalmente para realizar cálculos ou devolver informação, podendo devolver um único valor ou uma tabela. Ao contrário das Stored Procedures, podem ser utilizadas diretamente num SELECT, mas não permitem alterar os dados das tabelas permanentes da base de dados.
Um exemplo em que devemos utilizar uma Stored Procedure é na eliminação de um funcionário e dos seus dependentes. Por outro lado, podemos utilizar uma UDF para obter os funcionários de um departamento que recebem um salário superior à média desse departament
```
