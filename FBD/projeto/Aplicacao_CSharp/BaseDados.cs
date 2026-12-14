using System;
using System.Configuration;
using System.Data;
using System.Data.SqlClient;

namespace GestaoPrisional
{
    internal sealed class BaseDados
    {
        private readonly string cadeiaLigacao;

        public BaseDados()
        {
            try
            {
                ConfigurationManager.RefreshSection("connectionStrings");
                var configuracao = ConfigurationManager.ConnectionStrings["p1g7"];
                if (configuracao == null)
                    throw new InvalidOperationException("Indica a ligação p1g7 em Ligacao.local.config.");

                var opcoes = new SqlConnectionStringBuilder(configuracao.ConnectionString);
                if (string.IsNullOrEmpty(opcoes.Password) || opcoes.Password == "COLOCA_AQUI")
                    throw new InvalidOperationException("Preenche a palavra-passe no ficheiro Ligacao.local.config, junto ao executável.");

                cadeiaLigacao = opcoes.ConnectionString;
            }
            catch (Exception erro) when (erro is ConfigurationErrorsException || erro is ArgumentException)
            {
                throw new InvalidOperationException("Revê o ficheiro Ligacao.local.config, junto ao executável.");
            }
        }

        // criar uma SqlConnection.
        private SqlConnection GetSGBDConnection()
        {
            return new SqlConnection(cadeiaLigacao);
        }

        public DataTable Consultar(string sql, params SqlParameter[] parametros)
        {   //using garante que os recursos são fechados automaticamente quando saimos do bloco de código
            using (var conexao = GetSGBDConnection())
            using (var comando = new SqlCommand(sql, conexao))
            {
                comando.Parameters.AddRange(parametros);
                conexao.Open();
                using (var reader = comando.ExecuteReader())
                {
                    var dados = new DataTable();
                    dados.Load(reader);
                    return dados;
                }
            }
        }

        public void Executar(string procedure, params SqlParameter[] parametros)
        {
            using (var conexao = GetSGBDConnection())
            using (var comando = new SqlCommand(procedure, conexao))
            {
                comando.CommandType = CommandType.StoredProcedure;
                comando.Parameters.AddRange(parametros);
                conexao.Open();
                comando.ExecuteNonQuery();
            }
        }

        public static SqlParameter Parametro(string nome, SqlDbType tipo, object valor, int tamanho = 0)
        {
            var parametro = tamanho > 0
                ? new SqlParameter(nome, tipo, tamanho)
                : new SqlParameter(nome, tipo);
            parametro.Value = valor ?? DBNull.Value;
            return parametro;
        }
    }
}
