# Gestão Prisional · Windows Forms

A aplicação trabalha com a base `p1g7` da universidade e o schema `Prisao`. Usa C#, .NET Framework 4.8 e ADO.NET, como o exemplo de Windows Forms da aula 7.

### Abrir a aplicação compilada

1. Confirma no SSMS que consegues abrir a `p1g7` e que a base tem os objetos da versão simplificada do SQL. O DDL recria as tabelas e apaga os dados que já lá estiverem.
2. Na pasta `app`, abre `Ligacao.local.config` com o Bloco de Notas. Substitui `COLOCA_AQUI` pela palavra-passe do SQL Server. Se o ficheiro ainda não existir, copia `Ligacao.exemplo.config` para a pasta `app` com o nome `Ligacao.local.config`.
3. Confirma que `Data Source` e `User ID` coincidem com o SSMS. Se no SSMS usas **Confiar no certificado do servidor**, põe `TrustServerCertificate=True` para esse servidor. Para uma palavra-passe com `&`, escreve `&amp;` no XML. Se a palavra-passe tiver ponto e vírgula, escreve-a entre aspas XML, por exemplo `Password=&quot;exemplo;123&quot;`.
4. Abre `GestaoPrisional.exe`. A aplicação liga à `p1g7` e carrega os presos ao arrancar. Se estiveres fora da rede da universidade, usa o mesmo acesso de rede que usas para chegar ao servidor a partir do SSMS.

`Ligacao.local.config` fica excluído do Git. O ficheiro contém a palavra-passe em texto, por isso cada elemento do grupo deve preencher a sua cópia local.

### Abrir o código no Visual Studio

Copia `Ligacao.exemplo.config` para `Ligacao.local.config` ao lado de `GestaoPrisional.csproj` e preenche a palavra-passe nessa cópia se fores executar pelo Visual Studio. Abre o projeto e carrega em **F5**. Também podes compilar com `dotnet build GestaoPrisional.csproj` se tiveres o SDK e o .NET Framework 4.8 Developer Pack.

`BaseDados.cs` segue o material *C# .NET & SQL Server* da aula prática 7. Cria uma `SqlConnection`, usa `Open` e `SqlCommand` e escolhe `ExecuteReader` para consultas ou `ExecuteNonQuery` para alterações. Os blocos `using` fecham a ligação quando a operação termina.

| Separador | Leitura | Operações de escrita |
|---|---|---|
| Presos | Lista por número de recluso, cela atual e histórico de ocupações | `RegistarPreso`, `TransferirPreso` |
| Celas | Lotação e vagas | |
| Pessoas | Presos, visitantes, funcionários e guardas | `RegistarVisitante`, `AtualizarPessoa` |
| Visitas | Visitas e quem as supervisionou. O formulário de registo mostra os pares autorizados | `AutorizarVisitante`, `RegistarVisita` |
| Condenações | Condenações e respetivos crimes | `RegistarCondenacao`, `AdicionarCrime` |
| Guardas | Destacamentos e consulta de guardas em serviço por data e hora | `DestacarGuarda` |

Os formulários usam `SqlParameter` para enviar os valores ao SQL Server. As procedures, constraints e triggers da BD continuam a aplicar as regras do projeto. Por exemplo, ao clicar em **Transferir**, a aplicação envia o ID do preso, a cela de destino e a data a `Prisao.TransferirPreso`. A procedure fecha a ocupação anterior e cria a nova dentro de uma transação. Se o SQL Server rejeitar a transferência, a aplicação mostra o erro devolvido.
