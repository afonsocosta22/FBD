using System;
using System.Collections.Generic;
using System.Data.SqlClient;
using System.Linq;

namespace GestaoPrisional
{
    // Transforma os erros do SQL Server em mensagens que se percebem.
    // Os triggers e as procedures já devolvem mensagens em português (RAISERROR);
    // aqui só traduzimos as constraints (PK, UNIQUE, CHECK e FK), que o SQL Server
    // descreve em inglês com o nome da constraint entre aspas.
    internal static class MensagensErro
    {
        private static readonly Dictionary<string, string> constraints = new Dictionary<string, string>
        {
            { "UQ_Pessoa_NIF", "Já existe uma pessoa com esse NIF." },
            { "CK_Pessoa_NIF", "O NIF tem de ter 9 dígitos." },
            { "CK_Pessoa_CodPostal", "O código postal tem de ter o formato 0000-000." },
            { "CK_Pessoa_DataNasc", "A data de nascimento não pode ser no futuro." },
            { "UQ_Preso_NumRecluso", "Já existe um preso com esse número de recluso." },
            { "UQ_Funcionario_Num", "Já existe um funcionário com esse número." },
            { "PK_Cela", "Já existe uma cela com esse número neste bloco. Escolhe outro número." },
            { "FK_Cela_Bloco", "O bloco selecionado já não existe. Volta a abrir o formulário." },
            { "CK_Cela_Numero", "O número da cela tem de ser positivo." },
            { "CK_Cela_Capacidade", "A cela só pode ter 1 ou 2 lugares." },
            { "CK_Cela_Tipo", "Escolhe individual, partilhada ou isolamento." },
            { "PK_Ocupacao", "Este preso já tem uma ocupação a começar nessa data." },
            { "UQ_Ocupacao_Ativa", "Este preso já tem uma cela atual." },
            { "CK_Ocupacao_Datas", "A transferência tem de ser pelo menos um dia depois da entrada na cela atual." },
            { "FK_Ocupacao_Cela", "Essa cela não existe." },
            { "PK_Autorizacao", "Este visitante já está autorizado a visitar este preso." },
            { "FK_Visita_Autorizacao", "Este visitante não está autorizado a visitar este preso." },
            { "CK_Visita_Duracao", "A visita tem de durar entre 1 e 240 minutos." },
            { "CK_Visita_Guarda", "O guarda não pode ser o próprio visitante." },
            { "PK_Condenacao_Crime", "Esse crime já faz parte desta condenação." },
            { "CK_Condenacao_Pena", "A pena tem de ser de pelo menos 1 mês." },
            { "UQ_Turno", "Já existe um turno nesse dia a começar a essa hora." },
            { "CK_Turno_Horas", "A hora de fim tem de ser depois da hora de início (para acabar à meia-noite usa 23:59)." },
            { "PK_Destacamento", "Esse guarda já está destacado nesse turno (num turno, um guarda só está num bloco)." }
        };

        public static string Texto(Exception erro)
        {
            var sql = erro as SqlException;
            if (sql == null)
                return erro.Message;

            if (sql.Number == 18456)
                return "O SQL Server recusou o login. Revê o utilizador e a palavra-passe no Ligacao.local.config.";
            if (sql.Number == -2)
                return "O SQL Server demorou demasiado a responder. Confirma que estás na rede da UA (ou na VPN).";

            var mensagens = new List<string>();
            foreach (SqlError e in sql.Errors)
            {
                // Estes números são só avisos que acompanham o erro principal:
                // 3621 "The statement has been terminated" (vem com cada violação de constraint),
                // 3609, 3616 e 266 (o trigger fez ROLLBACK e a transação acabou a meio).
                if (e.Number == 3621 || e.Number == 3609 || e.Number == 3616 || e.Number == 266)
                    continue;
                mensagens.Add(Traduzir(e.Message));
            }
            return mensagens.Count > 0 ? string.Join(Environment.NewLine, mensagens.Distinct()) : sql.Message;
        }

        private static string Traduzir(string mensagem)
        {
            foreach (var regra in constraints)
            {
                if (mensagem.Contains("'" + regra.Key + "'") || mensagem.Contains("\"" + regra.Key + "\""))
                    return regra.Value;
            }
            return mensagem;
        }
    }
}
