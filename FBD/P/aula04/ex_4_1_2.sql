USE p1g7;
GO

CREATE SCHEMA Voos;
GO


CREATE TABLE Voos.Airport (
    Airport_code VARCHAR(10) PRIMARY KEY,
    Name VARCHAR(100) NOT NULL,
    City VARCHAR(100) NOT NULL,
    State VARCHAR(100)
);
GO


CREATE TABLE Voos.Airplane_Type (
    Type_name VARCHAR(50) PRIMARY KEY,
    Company VARCHAR(100) NOT NULL,
    Max_seats INT NOT NULL
);
GO


CREATE TABLE Voos.Airplane (
    Airplane_id INT PRIMARY KEY,
    Total_no_of_seats INT NOT NULL,
    Airplane_type_name VARCHAR(50) NOT NULL,

    FOREIGN KEY (Airplane_type_name)
        REFERENCES Voos.Airplane_Type(Type_name)
);
GO


CREATE TABLE Voos.Flight (
    Flight_number INT PRIMARY KEY,
    Airline VARCHAR(100) NOT NULL,
    Weekdays VARCHAR(50)
);
GO


CREATE TABLE Voos.Can_Land (
    Airport_code VARCHAR(10),
    Type_name VARCHAR(50),

    PRIMARY KEY (Airport_code, Type_name),

    FOREIGN KEY (Airport_code)
        REFERENCES Voos.Airport(Airport_code),

    FOREIGN KEY (Type_name)
        REFERENCES Voos.Airplane_Type(Type_name)
);
GO


CREATE TABLE Voos.Flight_Leg (
    Flight_number INT,
    Leg_no INT,

    Departure_airport_code VARCHAR(10) NOT NULL,
    Scheduled_dep_time TIME NOT NULL,

    Arrival_airport_code VARCHAR(10) NOT NULL,
    Scheduled_arr_time TIME NOT NULL,

    PRIMARY KEY (Flight_number, Leg_no),

    FOREIGN KEY (Flight_number)
        REFERENCES Voos.Flight(Flight_number),

    FOREIGN KEY (Departure_airport_code)
        REFERENCES Voos.Airport(Airport_code),

    FOREIGN KEY (Arrival_airport_code)
        REFERENCES Voos.Airport(Airport_code)
);
GO


CREATE TABLE Voos.Fare (
    Flight_number INT,
    Code VARCHAR(20),
    Amount DECIMAL(10,2) NOT NULL,
    Restrictions VARCHAR(200),

    PRIMARY KEY (Flight_number, Code),

    FOREIGN KEY (Flight_number)
        REFERENCES Voos.Flight(Flight_number)
);
GO


CREATE TABLE Voos.Leg_Instance (
    Flight_number INT,
    Leg_no INT,
    Date DATE,
    No_of_avail_seats INT NOT NULL,
    Airplane_id INT NOT NULL,
    Departure_airport_code VARCHAR(10) NOT NULL,
    Dep_time TIME,
    Arrival_airport_code VARCHAR(10) NOT NULL,
    Arr_time TIME,
    PRIMARY KEY (Flight_number, Leg_no, Date),
    FOREIGN KEY (Flight_number, Leg_no)
        REFERENCES Voos.Flight_Leg(Flight_number, Leg_no),

    FOREIGN KEY (Airplane_id)
        REFERENCES Voos.Airplane(Airplane_id),

    FOREIGN KEY (Departure_airport_code)
        REFERENCES Voos.Airport(Airport_code),

    FOREIGN KEY (Arrival_airport_code)
        REFERENCES Voos.Airport(Airport_code)
);
GO


CREATE TABLE Voos.Seat (
    Flight_number INT,
    Leg_no INT,
    Date DATE,
    Seat_no VARCHAR(10),

    Customer_name VARCHAR(100) NOT NULL,
    Cphone VARCHAR(20),

    PRIMARY KEY (Flight_number, Leg_no, Date, Seat_no),

    FOREIGN KEY (Flight_number, Leg_no, Date)
        REFERENCES Voos.Leg_Instance(Flight_number, Leg_no, Date)
);
GO

