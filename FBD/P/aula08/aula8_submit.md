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
... Write here your answer ...
```

### *d)* 

```
... Write here your answer ...
```

### *e)* 

```
... Write here your answer ...
```

### *f)* 

```
... Write here your answer ...
```

### *g)* 

```
... Write here your answer ...
```

### *h)* 

```
... Write here your answer ...
```

### *i)* 

```
... Write here your answer ...
```
