/**
 * TEAM COLLAZO — recebe as respostas do diagnóstico numa Planilha Google.
 *
 * COMO CONECTAR / ATUALIZAR:
 * 1. Na planilha: Extensões > Apps Script.
 * 2. Apague o que estiver lá, cole TODO este arquivo e clique em Salvar.
 * 3. Primeira vez: Implantar > Nova implantação > App da Web
 *      (Executar como: Eu · Quem pode acessar: Qualquer pessoa)
 *    Atualizando: Implantar > Gerenciar implantações > lápis (Editar)
 *      > Versão: Nova versão > Implantar  (o link continua o mesmo)
 *
 * Cada pessoa que terminar o formulário vira uma linha nova.
 * Perguntas novas no formulário viram colunas novas automaticamente.
 */

// Nome bonito de cada coluna (o que não estiver aqui usa o próprio código da pergunta)
const TITULOS = {
  data: "Data", perfil: "Perfil", pontuacao: "Pontuação", nome: "Nome", whatsapp: "WhatsApp",
  idade: "Idade", instagram: "Instagram", profissao: "Profissão", experiencia: "Tempo de treino",
  academia: "Onde treina", nutricao: "Nutrição", objetivo: "Objetivo", situacao: "Situação atual",
  seis_meses: "Daqui a 6 meses", expectativa: "O que espera do acompanhamento",
  gasto_atual: "Gasto atual", comprometimento: "Compromisso", investimento: "Investiria",
  por_que_escolheu: "Por que o TEAM COLLAZO", como_conheceu: "Como conheceu", origem: "Origem"
};

function doPost(e) {
  const lock = LockService.getScriptLock();
  lock.waitLock(10000);
  try {
    const aba = SpreadsheetApp.getActiveSpreadsheet().getSheets()[0];
    const p = (e && e.parameter) || {};

    // lê o cabeçalho atual e descobre o código de cada coluna
    const ultimaCol = aba.getLastColumn();
    const cabecalho = ultimaCol ? aba.getRange(1, 1, 1, ultimaCol).getValues()[0] : [];
    const porTitulo = {};
    Object.keys(TITULOS).forEach(function (k) { porTitulo[TITULOS[k]] = k; });
    const codigos = cabecalho.map(function (t) { return porTitulo[t] || t; });

    // adiciona colunas para perguntas novas
    Object.keys(p).forEach(function (k) {
      if (k === "form-name" || k === "bot-field") return;
      if (codigos.indexOf(k) === -1) {
        codigos.push(k);
        aba.getRange(1, codigos.length).setValue(TITULOS[k] || k).setFontWeight("bold");
      }
    });
    if (aba.getFrozenRows() === 0) aba.setFrozenRows(1);

    aba.appendRow(codigos.map(function (k) { return p[k] || ""; }));
    return ContentService.createTextOutput("ok");
  } finally {
    lock.releaseLock();
  }
}
