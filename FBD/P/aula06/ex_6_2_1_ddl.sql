

USE p1g7;
GO

CREATE SCHEMA Company;
GO

CREATE TABLE Company.Employee (
    Fname       VARCHAR(15)    NOT NULL,
    Minit       CHAR(1),
    Lname       VARCHAR(15)    NOT NULL,
    Ssn         CHAR(9)        NOT NULL,
    Bdate       DATE,
    Address     VARCHAR(50),
    Sex         CHAR(1)        CHECK (Sex IN ('M', 'F')),
    Salary      DECIMAL(10,2)  CHECK (Salary >= 0),
    Super_ssn   CHAR(9),
    Dno         INT,
    PRIMARY KEY (Ssn)
);

CREATE TABLE Company.Department (
    Dname           VARCHAR(30)  NOT NULL UNIQUE,
    Dnumber         INT          NOT NULL,
    Mgr_ssn         CHAR(9),
    Mgr_start_date  DATE,
    PRIMARY KEY (Dnumber)
);

CREATE TABLE Company.Dept_locations (
    Dnumber    INT          NOT NULL,
    Dlocation  VARCHAR(30)  NOT NULL,
    PRIMARY KEY (Dnumber, Dlocation),
    FOREIGN KEY (Dnumber) REFERENCES Company.Department(Dnumber)
);

CREATE TABLE Company.Project (
    Pname      VARCHAR(30)  NOT NULL UNIQUE,
    Pnumber    INT          NOT NULL,
    Plocation  VARCHAR(30),
    Dnum       INT          NOT NULL,
    PRIMARY KEY (Pnumber),
    FOREIGN KEY (Dnum) REFERENCES Company.Department(Dnumber)
);

CREATE TABLE Company.Works_on (
    Essn   CHAR(9)       NOT NULL,
    Pno    INT           NOT NULL,
    Hours  DECIMAL(4,1)  CHECK (Hours >= 0),
    PRIMARY KEY (Essn, Pno),
    FOREIGN KEY (Essn) REFERENCES Company.Employee(Ssn),
    FOREIGN KEY (Pno)  REFERENCES Company.Project(Pnumber)
);

CREATE TABLE Company.Dependent (
    Essn            CHAR(9)      NOT NULL,
    Dependent_name  VARCHAR(30)  NOT NULL,
    Sex             CHAR(1)      CHECK (Sex IN ('M', 'F')),
    Bdate           DATE,
    Relationship    VARCHAR(15),
    PRIMARY KEY (Essn, Dependent_name),
    FOREIGN KEY (Essn) REFERENCES Company.Employee(Ssn)
);
GO

ALTER TABLE Company.Employee
    ADD FOREIGN KEY (Super_ssn) REFERENCES Company.Employee(Ssn);

ALTER TABLE Company.Employee
    ADD FOREIGN KEY (Dno) REFERENCES Company.Department(Dnumber);

ALTER TABLE Company.Department
    ADD FOREIGN KEY (Mgr_ssn) REFERENCES Company.Employee(Ssn);
GO