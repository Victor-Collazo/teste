/**
 * TEAM COLLAZO — recebe as respostas do diagnóstico numa Planilha Google.
 *
 * COMO CONECTAR (uma vez só, leva uns 5 minutos):
 * 1. Crie uma Planilha Google nova (ex: "Leads Diagnóstico").
 * 2. No menu: Extensões > Apps Script.
 * 3. Apague o que estiver lá, cole TODO este arquivo e clique em Salvar.
 * 4. Clique em Implantar > Nova implantação > tipo "App da Web".
 *      Executar como: Eu
 *      Quem pode acessar: Qualquer pessoa
 *    Clique em Implantar e autorize com sua conta Google.
 * 5. Copie o link do "App da Web" (termina em /exec)
 *    e cole em CONFIG.planilha no arquivo index.html.
 *
 * Cada pessoa que terminar o formulário vira uma linha nova na planilha.
 */

const COLUNAS = [
  "data", "perfil", "pontuacao", "nome", "whatsapp", "idade", "instagram",
  "profissao", "experiencia", "academia", "nutricao", "objetivo", "situacao",
  "seis_meses", "gasto_atual", "comprometimento", "investimento",
  "por_que_escolheu", "origem"
];

const TITULOS = [
  "Data", "Perfil", "Pontuação", "Nome", "WhatsApp", "Idade", "Instagram",
  "Profissão", "Tempo de treino", "Onde treina", "Nutrição", "Objetivo", "Situação atual",
  "Daqui a 6 meses", "Gasto atual", "Compromisso", "Investiria",
  "Por que o TEAM COLLAZO", "Origem"
];

function doPost(e) {
  const aba = SpreadsheetApp.getActiveSpreadsheet().getSheets()[0];
  if (aba.getLastRow() === 0) {
    aba.appendRow(TITULOS);
    aba.getRange(1, 1, 1, TITULOS.length).setFontWeight("bold");
    aba.setFrozenRows(1);
  }
  const p = (e && e.parameter) || {};
  aba.appendRow(COLUNAS.map(function (c) { return p[c] || ""; }));
  return ContentService.createTextOutput("ok");
}
