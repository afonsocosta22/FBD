USE p1g7;
GO

CREATE TABLE Cliente (
    NIF CHAR(9) PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    endereco VARCHAR(200),
    num_carta VARCHAR(20)
);
GO


CREATE TABLE Balcao (
    numero INT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    endereco VARCHAR(200)
);
GO


CREATE TABLE Tipo_Veiculo (
    codigo INT PRIMARY KEY,
    designacao VARCHAR(100) NOT NULL,
    arcondicionado BIT
);
GO



CREATE TABLE Veiculo (
    matricula VARCHAR(10) PRIMARY KEY,
    ano INT,
    marca VARCHAR(50),
    codigo_tipo INT NOT NULL,

    FOREIGN KEY (codigo_tipo)
        REFERENCES Tipo_Veiculo(codigo)
);
GO


CREATE TABLE Ligeiro (
    codigo INT PRIMARY KEY,
    numlugares INT,
    portas INT,
    combustivel VARCHAR(30),

    FOREIGN KEY (codigo)
        REFERENCES Tipo_Veiculo(codigo)
);
GO


CREATE TABLE Pesado (
    codigo INT PRIMARY KEY,
    peso DECIMAL(10,2),
    passageiros INT,

    FOREIGN KEY (codigo)
        REFERENCES Tipo_Veiculo(codigo)
);
GO


CREATE TABLE Aluguer (
    numero INT PRIMARY KEY,
    data DATE NOT NULL,
    duracao INT NOT NULL,

    NIF_cliente CHAR(9) NOT NULL,
    numero_balcao INT NOT NULL,
    matricula_veiculo VARCHAR(10) NOT NULL,

    FOREIGN KEY (NIF_cliente)
        REFERENCES Cliente(NIF),

    FOREIGN KEY (numero_balcao)
        REFERENCES Balcao(numero),

    FOREIGN KEY (matricula_veiculo)
        REFERENCES Veiculo(matricula)
);
GO


CREATE TABLE Similaridade (
    codigo_tipo1 INT,
    codigo_tipo2 INT,

    PRIMARY KEY (codigo_tipo1, codigo_tipo2),

    FOREIGN KEY (codigo_tipo1)
        REFERENCES Tipo_Veiculo(codigo),

    FOREIGN KEY (codigo_tipo2)
        REFERENCES Tipo_Veiculo(codigo)
);
GO