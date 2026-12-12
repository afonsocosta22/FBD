/* =====================================================================
   FBD - Guião 9 - Problema 9.3  (índices para a BD Company)
   Correr na p1g7, onde está o schema Company (criado no guião 6).

   Ponto de partida: o SQL Server já cria um índice para cada PRIMARY KEY
   (clustered, por defeito) e para cada UNIQUE, mas NÃO cria índices para as
   FOREIGN KEY. Por isso só é preciso criar índices onde nenhum destes ajuda.
   ===================================================================== */

-- i.  O funcionário com determinado Ssn:
--     a PK de Employee (Ssn) já é um índice clustered. Não é preciso criar nada.

-- ii. O(s) funcionário(s) com determinado primeiro e último nome:
--     índice composto pelos dois atributos da pesquisa.
CREATE INDEX IX_Employee_Nome ON Company.Employee (Fname, Lname);

-- iii. Os funcionários que trabalham para determinado departamento:
--      Dno é uma FK, e as FKs não têm índice automático.
CREATE INDEX IX_Employee_Dno ON Company.Employee (Dno);

-- iv. Os funcionários que trabalham para determinado projeto:
--     a PK de Works_on é (Essn, Pno). Como Pno é a 2.ª coluna, a PK não ajuda a
--     pesquisar só por Pno. As folhas deste índice também guardam a chave do
--     clustered (Essn, Pno), por isso dá logo o Essn sem ir à tabela.
CREATE INDEX IX_Works_on_Pno ON Company.Works_on (Pno);

-- v.  Os dependentes de determinado funcionário:
--     a PK de Dependent é (Essn, Dependent_name) e Essn é a 1.ª coluna,
--     por isso a PK já serve. Não é preciso criar nada.

-- vi. Os projetos associados a determinado departamento:
--     Dnum é uma FK sem índice.
CREATE INDEX IX_Project_Dnum ON Company.Project (Dnum);

-- Department e Dept_locations: as pesquisas pedidas não precisam de mais índices
-- (Dnumber é PK, Dname é UNIQUE, e a PK de Dept_locations começa por Dnumber).
GO
