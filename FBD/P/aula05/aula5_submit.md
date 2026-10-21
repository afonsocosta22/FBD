# BD: Guião 5


## ​Problema 5.1
 
### *a)*

```
(π Pname, Pnumber (project) ⨝ Pno=Pnumber (works_on)) ⨝.... 
```


### *b)* 

```
S = ρ S (σ Fname = 'Carlos' ∧ Minit = 'D' ∧ Lname = 'Gomes' (employee))
E = ρE (employee)
π E.Fname, E.Minit, E.Lname (E ⨝ E.Super_ssn = S.Ssn S)
```


### *c)* 

```
P = project ⨝ Pnumber = Pno works_on
γ Pname ; sum(Hours)->total_horas (P)
```


### *d)* 

```
π Fname, Minit, Lname (σ Dno = 3 and Hours > 20 and Pname='Aveiro Digital' ((employee ⨝ Ssn = Essn works_on)⨝ Pno = Pnumber project))
```


### *e)* 

```
π Fname, Minit, Lname (employee) - π Fname, Minit, Lname (employee ⨝ Ssn =Essn works_on)
```


### *f)* 

```
γ Dname; AVG(Salary)-> Media  (σ Sex = 'F' (department ⨝ Dnumber = Dno employee))
```


### *g)* 

```
σ Total > 2 (γ Ssn, Fname, Minit, Lname; COUNT(Dependent_name)-> Total  (employee ⨝ Ssn = Essn dependent))

```


### *h)* 

```
G = π Mgr_ssn->Ssn (department)
C = π Essn->Ssn (dependent)
R = G - C
π Fname, Minit, Lname, Ssn (employee ⨝ R)
```


### *i)* 

```
P = σ Plocation = 'Aveiro' (project)
W = works_on ⨝ Pno = Pnumber P
A = π Essn->Ssn (W)
L = σ Dlocation = 'Aveiro' (dept_location)
E = employee ⨝ Dno = Dnumber L
B = π Ssn (E)
R = A - B
π Fname, Minit, Lname, Address (employee ⨝ R)
```


## ​Problema 5.2

### *a)*

```
π nif, nome (fornecedor) - π nif, nome (fornecedor ⨝ nif = fornecedor encomenda)
```

### *b)* 

```
γ codProd; avg(unidades)-> Media_de_unidades (item)
```


### *c)* 

```
γ AVG(n_produtos)-> media (γ numEnc; count(codProd) -> n_produtos (item ⨝ numEnc = numero encomenda ))

```


### *d)* 

```
I = π numEnc, codProd, unidades->qtd (item)
F = π nif, nome->nome_fornecedor (fornecedor)
E = encomenda ⨝ numero = numEnc I
J = E ⨝ codProd = codigo produto
T = J ⨝ fornecedor = nif F
γ nif, nome_fornecedor, codigo, nome; sum(qtd)->quantidade (T)
```


## ​Problema 5.3

### *a)*

```
π numUtente, nome (paciente) - π numUtente, nome (paciente ⨝ prescricao)
```

### *b)* 

```
γ especialidade; count(numPresc)-> n_prescricoes (prescricao ⨝ numMedico = numSNS medico)
```


### *c)* 

```
γ farmacia; count(numPresc) -> n_prescricoes (σ farmacia != null (prescricao))
```


### *d)* 

```
π numRegFarm, farmaco.nome, formula (σ numReg = 906 (farmaco ⨝ numRegFarm = numReg farmaceutica))
```

### *e)* 

```
Pe = σ farmacia ≠ null (prescricao)
Je = Pe ⨝ prescricao.numPresc = presc_farmaco.numPresc presc_farmaco
Ke = Je ⨝ numRegFarm = numReg farmaceutica
γ farmacia, farmaceutica.nome; count(nomeFarmaco)->num_farmacos (Ke)
```

### *f)* 

```
Mf = π numUtente, numMedico (prescricao)
Cf = γ numUtente; count(numMedico)->num_medicos (Mf)
Df = σ num_medicos > 1 (Cf)
π numUtente, nome ((paciente) ⨝ (Df)
```
