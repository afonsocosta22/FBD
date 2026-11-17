# BD: Guião 7


## ​7.2 
 
### *a)*

```
Chave candidata: {Titulo_Livro, Nome_Autor}
  Titulo_Livro e Nome_Autor nunca aparecem do lado direito de nenhuma DF, logo
  têm de pertencer à chave. O fecho {Titulo_Livro, Nome_Autor}+ dá todos os atributos:
   -> Editor, Tipo_Livro, NoPaginas, Ano_Publicacao   (DF1)
   -> Preco                                          (DF2, via Tipo_Livro, NoPaginas)
   -> Afiliacao_Autor                                (DF3, via Nome_Autor)
   -> Endereco_Editor                                (DF4, via Editor)

A relação está na 1FN:
 - todos os atributos são atómicos e não há grupos repetitivos -> 1FN OK
 - NÃO está na 2FN porque existe uma dependência parcial de um atributo não-chave
   relativamente a parte da chave:
       Nome_Autor -> Afiliacao_Autor
   (Afiliacao_Autor depende só de Nome_Autor e não da chave completa)
```

### *b)* 

```
1FN -> 2FN: remover a dependência parcial Nome_Autor -> Afiliacao_Autor
            para uma relação própria.

-> Autor (_Nome_Autor_, Afiliacao_Autor)
-> Livro (_Titulo_Livro_, _Nome_Autor_, Tipo_Livro, NoPaginas, Preco, Editor,
          Endereco_Editor, Ano_Publicacao)
       Nome_Autor FK -> Autor

2FN -> 3FN: remover as dependências transitivas (não-chave -> não-chave):
   Tipo_Livro, NoPaginas -> Preco
   Editor -> Endereco_Editor

-> Autor  (_Nome_Autor_, Afiliacao_Autor)
-> Preco  (_Tipo_Livro_, _NoPaginas_, Preco)
-> Editor (_Editor_, Endereco_Editor)
-> Livro  (_Titulo_Livro_, _Nome_Autor_, Editor, Tipo_Livro, NoPaginas, Ano_Publicacao)
       Nome_Autor              FK -> Autor
       Editor                  FK -> Editor
       (Tipo_Livro, NoPaginas) FK -> Preco
```




## ​7.3
 
### *a)*

```
Chave de R: {A, B}

A e B nunca aparecem do lado direito de nenhuma DF, logo têm de estar na chave.

{A, B}+ = {A, B}
        -> C          ({A,B} -> {C})
        -> D, E       ({A} -> {D,E})
        -> F          ({B} -> {F})
        -> G, H       ({F} -> {G,H})
        -> I, J       ({D} -> {I,J})
        = {A,B,C,D,E,F,G,H,I,J}  = R

Nem A nem B, sozinhos, determinam R (A+ = {A,D,E,I,J}; B+ = {B,F,G,H}),
logo {A, B} é chave mínima.
```


### *b)* 

```
Dependências parciais (atributos não-chave que dependem só de parte da chave):
   A+ = {A, D, E, I, J}   -> D, E (diretamente) e I, J (via D) dependem só de A
   B+ = {B, F, G, H}      -> F (diretamente) e G, H (via F) dependem só de B

Na 2FN removem-se estes atributos para relações próprias
(as dependências transitivas D -> I,J e F -> G,H ficam para a 3FN):

-> R1 (_A_, D, E, I, J)
-> R2 (_B_, F, G, H)
-> R3 (_A_, _B_, C)
       A FK -> R1, B FK -> R2
```


### *c)* 

```
Dependências transitivas que restam (não-chave -> não-chave):
   em R1: D -> I, J
   em R2: F -> G, H
R3 não tem nenhuma.

-> R1 (_A_, D, E)        D FK -> R4
-> R4 (_D_, I, J)
-> R2 (_B_, F)           F FK -> R5
-> R5 (_F_, G, H)
-> R3 (_A_, _B_, C)      A FK -> R1, B FK -> R2

Todas as DFs originais ficam contidas numa só relação:
AB->C (R3), A->DE (R1), D->IJ (R4), B->F (R2), F->GH (R5).
```


## ​7.4
 
### *a)*

```
Chaves candidatas: {A, B} e {B, C}

B nunca aparece do lado direito de nenhuma DF, logo está em qualquer chave.

{A, B}+ = {A, B} -> C, D, E  ({A,B} -> {C,D,E})                   = R
{B, C}+ = {B, C} -> A        ({C} -> {A})
                 -> D, E     ({A,B} -> {C,D,E})                   = R
B+ = {B}; {B, D}+ = {B, D, E}  -> não são chaves

Atributos primos: A, B, C   |   Atributos não primos: D, E
```


### *b)* 

```
2FN: D e E (não primos) não dependem de parte de nenhuma chave -> está na 2FN.

3FN:
   D -> E : D não é superchave e E não é primo       -> viola a 3FN
   C -> A : C não é superchave, mas A é primo        -> não viola a 3FN

Decomposição (remover D -> E):

-> R1 (_D_, E)
-> R2 (_A_, _B_, C, D)       D FK -> R1
       (chaves candidatas de R2: {A,B} e {B,C})
```


### *c)* 

```
BCNF: todas as DFs têm de ter como lado esquerdo uma superchave.

   R1: D -> E          D é chave de R1                  OK
   R2: AB -> CD        AB é chave de R2                 OK
       BC -> AD        BC é chave de R2                 OK
       C -> A          C não é superchave de R2         viola a BCNF

Decomposição (remover C -> A de R2):

-> R1 (_D_, E)
-> R3 (_C_, A)
-> R4 (_B_, _C_, D)          C FK -> R3, D FK -> R1

Em todas as relações o lado esquerdo de cada DF é chave -> BCNF.
Nota: a decomposição é sem perdas (R3 ∩ R4 = {C}, chave de R3), mas perde-se a DF
{A,B} -> {C,D}: já não está contida numa só relação (A está em R3, B e D em R4).
É o preço habitual de passar da 3FN para a BCNF.
```



## ​7.5
 
### *a)*

```
Chave de R: {A, B}

A e B nunca aparecem do lado direito de nenhuma DF, logo têm de estar na chave.

{A, B}+ = {A, B}
        -> C, D, E    ({A,B} -> {C,D,E})
        = R

A+ = {A, C, D}   ({A} -> {C}, {C} -> {D})   -> não é chave
B+ = {B}                                     -> não é chave
{A, B} é a única chave candidata.
Atributos primos: A, B   |   Atributos não primos: C, D, E
```

### *b)* 

```
Dependência parcial: A+ = {A, C, D}
   C (diretamente) e D (via C) dependem só de A (parte da chave).
(a dependência transitiva C -> D fica para a 3FN)

-> R1 (_A_, C, D)
-> R2 (_A_, _B_, E)       A FK -> R1
```


### *c)* 

```
Dependência transitiva em R1: C -> D  (C não é chave de R1 e D não é primo)

-> R3 (_A_, C)            C FK -> R4
-> R4 (_C_, D)
-> R2 (_A_, _B_, E)       A FK -> R3
```

### *d)* 

```
A decomposição da 3FN já está em BCNF: em todas as relações o lado esquerdo
de cada DF é uma superchave.
   R3: A -> C          A é chave de R3
   R4: C -> D          C é chave de R4
   R2: AB -> E         AB é chave de R2

-> R3 (_A_, C)
-> R4 (_C_, D)
-> R2 (_A_, _B_, E)

Nenhuma DF é perdida: A->C (R3), C->D (R4), AB->E (R2).
```