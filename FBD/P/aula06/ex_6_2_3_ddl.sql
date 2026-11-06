USE p1g7;
GO

CREATE SCHEMA Prescricao;
GO

CREATE TABLE Prescricao.Medico (
    numSNS         INT           NOT NULL,
    nome           VARCHAR(100)  NOT NULL,
    especialidade  VARCHAR(50),
    PRIMARY KEY (numSNS)
);

CREATE TABLE Prescricao.Paciente (
    numUtente  INT           NOT NULL,
    nome       VARCHAR(100)  NOT NULL,
    dataNasc   DATE,
    endereco   VARCHAR(100),
    PRIMARY KEY (numUtente)
);

CREATE TABLE Prescricao.Farmacia (
    nome      VARCHAR(50)   NOT NULL,
    telefone  INT,
    endereco  VARCHAR(100),
    PRIMARY KEY (nome)
);

CREATE TABLE Prescricao.Farmaceutica (
    numReg    INT           NOT NULL,
    nome      VARCHAR(50)   NOT NULL,
    endereco  VARCHAR(100),
    PRIMARY KEY (numReg)
);

-- Entidade fraca: o nome so e unico dentro da mesma farmaceutica
CREATE TABLE Prescricao.Farmaco (
    numRegFarm  INT          NOT NULL,
    nome        VARCHAR(50)  NOT NULL,
    formula     VARCHAR(30),
    PRIMARY KEY (numRegFarm, nome),
    FOREIGN KEY (numRegFarm) REFERENCES Prescricao.Farmaceutica(numReg)
);

-- farmacia e dataProc ficam a NULL enquanto a prescricao nao for processada
CREATE TABLE Prescricao.Prescricao (
    numPresc   INT          NOT NULL,
    numUtente  INT          NOT NULL,
    numMedico  INT          NOT NULL,
    farmacia   VARCHAR(50),
    dataProc   DATE,
    PRIMARY KEY (numPresc),
    FOREIGN KEY (numUtente) REFERENCES Prescricao.Paciente(numUtente),
    FOREIGN KEY (numMedico) REFERENCES Prescricao.Medico(numSNS),
    FOREIGN KEY (farmacia)  REFERENCES Prescricao.Farmacia(nome),
    CHECK ((farmacia IS NULL AND dataProc IS NULL) OR (farmacia IS NOT NULL AND dataProc IS NOT NULL))
);

CREATE TABLE Prescricao.Presc_farmaco (
    numPresc     INT          NOT NULL,
    numRegFarm   INT          NOT NULL,
    nomeFarmaco  VARCHAR(50)  NOT NULL,
    PRIMARY KEY (numPresc, numRegFarm, nomeFarmaco),
    FOREIGN KEY (numPresc) REFERENCES Prescricao.Prescricao(numPresc),
    FOREIGN KEY (numRegFarm, nomeFarmaco) REFERENCES Prescricao.Farmaco(numRegFarm, nome)
);
GO