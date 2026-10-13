USE p1g7;
GO

CREATE SCHEMA Medicamentos;
GO


CREATE TABLE Medicamentos.Paciente (
    num_utente INT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    data_nascimento DATE,
    endereco VARCHAR(200)
);
GO


CREATE TABLE Medicamentos.Medico (
    num_SNS INT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    especialidade VARCHAR(100)
);
GO


CREATE TABLE Medicamentos.Farmacia (
    NIF CHAR(9) PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    endereco VARCHAR(200),
    telefone VARCHAR(20)
);
GO


CREATE TABLE Medicamentos.Farmaceutica (
    num_registo_nacional INT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    endereco VARCHAR(200),
    telefone VARCHAR(20)
);
GO


CREATE TABLE Medicamentos.Farmaco (
    num_registo_farmaceutica INT,
    nome_comercial VARCHAR(100),
    formula VARCHAR(200),

    PRIMARY KEY (num_registo_farmaceutica, nome_comercial),

    FOREIGN KEY (num_registo_farmaceutica)
        REFERENCES Medicamentos.Farmaceutica(num_registo_nacional)
);
GO


CREATE TABLE Medicamentos.Prescricao (
    num_prescricao INT PRIMARY KEY,
    data DATE NOT NULL,

    num_utente_paciente INT NOT NULL,
    num_SNS_medico INT NOT NULL,

    NIF_farmacia CHAR(9),
    data_processamento DATE,

    FOREIGN KEY (num_utente_paciente)
        REFERENCES Medicamentos.Paciente(num_utente),

    FOREIGN KEY (num_SNS_medico)
        REFERENCES Medicamentos.Medico(num_SNS),

    FOREIGN KEY (NIF_farmacia)
        REFERENCES Medicamentos.Farmacia(NIF)
);
GO


CREATE TABLE Medicamentos.Inclui (
    num_prescricao INT,
    num_registo_farmaceutica INT,
    nome_comercial_farmaco VARCHAR(100),

    PRIMARY KEY (
        num_prescricao,
        num_registo_farmaceutica,
        nome_comercial_farmaco
    ),

    FOREIGN KEY (num_prescricao)
        REFERENCES Medicamentos.Prescricao(num_prescricao),

    FOREIGN KEY (num_registo_farmaceutica, nome_comercial_farmaco)
        REFERENCES Medicamentos.Farmaco(
            num_registo_farmaceutica,
            nome_comercial
        )
);
GO


CREATE TABLE Medicamentos.Vende (
    NIF_farmacia CHAR(9),
    num_registo_farmaceutica INT,
    nome_comercial_farmaco VARCHAR(100),

    PRIMARY KEY (
        NIF_farmacia,
        num_registo_farmaceutica,
        nome_comercial_farmaco
    ),

    FOREIGN KEY (NIF_farmacia)
        REFERENCES Medicamentos.Farmacia(NIF),

    FOREIGN KEY (num_registo_farmaceutica, nome_comercial_farmaco)
        REFERENCES Medicamentos.Farmaco(
            num_registo_farmaceutica,
            nome_comercial
        )
);
GO