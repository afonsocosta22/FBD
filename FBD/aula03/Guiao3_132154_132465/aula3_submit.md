# BD: Guião 3


## ​Problema 3.1
 
### *a)*

```
Cliente(NIF, nome, endereco, num_carta)
Aluguer(NIF_Cliente, numero_balcao, matricula_veiculo, número, duracao, data)
Balcao(numero, nome, endereco)
Veiculo(matricula, marca, ano, codigo_tipo_veiculo)
Tipo_Veiculo(codigo, arcondicionado, designacao)
Similaridade(codigo_tipo_veiculo1, codigo_tipo_veiculo2)
Ligeiro(codigo_tipo_veiculo, numlugares, portas, combustivel)
Pesado(codigo_tipo_veiculo, peso, passageiros)

```


### *b)* 

```
| Tabela | Chaves candidatas | Chave primária | Chaves estrangeiras |
| Cliente | {NIF}, {num_carta} | NIF | nenhuma |
| Balcao | {numero} | numero | nenhuma |
| Tipo_Veiculo | {codigo} | codigo | nenhuma |
| Veiculo | {matricula} | matricula | codigo_tipo_veiculo → Tipo_Veiculo(codigo) |
| Aluguer | {numero} | numero | NIF_Cliente → Cliente(NIF); numero_balcao → Balcao(numero); matricula_veiculo → Veiculo      (matricula) |
| Similaridade | {codigo_tipo_veiculo1, codigo_tipo_veiculo2} | (codigo_tipo_veiculo1, codigo_tipo_veiculo2) | codigo_tipo_veiculo1 → Tipo_Veiculo(codigo); codigo_tipo_veiculo2 → Tipo_Veiculo(codigo) |
| Ligeiro | {codigo_tipo_veiculo} | codigo_tipo_veiculo | codigo_tipo_veiculo → Tipo_Veiculo(codigo) |
| Pesado | {codigo_tipo_veiculo} | codigo_tipo_veiculo | codigo_tipo_veiculo → Tipo_Veiculo(codigo) |
```


### *c)* 

![ex_3_1c!](ex_3_1c.png "AnImage")


## ​Problema 3.2

### *a)*

```
Airport(Airport_code, City, State, Name)
Airplane_Type(Type_name, Max_seats, Company)
Airplane(Airplane_id, Total_no_of_seats, Airplane_Type_name)
Flight(Number, Airline, Weekdays)
Flight_Leg(Flight_number, Leg_no, Dep_airport, Scheduled_dep_time, Arr_Airport, Scheduled_arr_time)
Fare(Flight_number, Code, Amount, Restrictions)
Leg_Instance(Flight_number, Leg_no, Date, No_of_avail_seats, Airplane_Id, Dep_airport, Dep_time, Arr_airport, Arr_time)
Seat(Flight_number, Leg_no, Date, Seat_no, Customer_name, Cphone)
Can_Land(Airport_code, Type_name)
```


### *b)* 

```
| Tabela | Chaves candidatas | Chave primária | Chaves estrangeiras |
| Airport | {Airport_code} | Airport_code | nenhuma |
| Airplane_Type | {Type_name} | Type_name | nenhuma |
| Airplane | {Airplane_id} | Airplane_id | Airplane_Type_name → Airplane_Type(Type_name) |
| Flight | {Number} | Number | nenhuma |
| Flight_Leg | {Flight_number, Leg_no} | (Flight_number, Leg_no) | Flight_number → Flight(Number); Dep_airport → Airport(Airport_code); Arr_airport → Airport(Airport_code) |
| Fare | {Flight_number, Code} | (Flight_number, Code) | Flight_number → Flight(Number) |
| Leg_Instance | {Flight_number, Leg_no, Date} | (Flight_number, Leg_no, Date) | (Flight_number, Leg_no) → Flight_Leg(Flight_number, Leg_no); Airplane_id → Airplane(Airplane_id); Dep_airport → Airport(Airport_code); Arr_airport → Airport(Airport_code) |
| Seat | {Flight_number, Leg_no, Date, Seat_no} | (Flight_number, Leg_no, Date, Seat_no) | (Flight_number, Leg_no, Date) → Leg_Instance(Flight_number, Leg_no, Date) |
| Can_Land | {Airport_code, Type_name} | (Airport_code, Type_name) | Airport_code → Airport(Airport_code); Type_name → Airplane_Type(Type_name) |
```


### *c)* 

![ex_3_2c!](ex_3_2c.png "AnImage")


## ​Problema 3.3


### *a)* 2.1

![ex_3_3_a!](ex_3_3_a.png "AnImage")

### *b)* 2.2

![ex_3_3_b!](ex_3_3b.png "AnImage")

### *c)* 2.3

![ex_3_3_c!](ex_3_3c.png "AnImage")

### *d)* 2.4

![ex_3_3_d!](ex_3_3_d.png "AnImage")