Quero adicionar uma página nova ao meu site, no endereço /diagnostico (profvictorcollazo.com/diagnostico).

Essa página é um formulário interativo que já está pronto. É um arquivo HTML completo e independente (HTML, CSS e JavaScript no mesmo arquivo, com a logo embutida). Vou te enviar o arquivo index.html junto com esta mensagem.

O que eu preciso:

1. Publique esse arquivo EXATAMENTE como está, sem alterar nenhuma linha: nem textos, nem cores, nem fontes, nem o JavaScript. Não reescreva, não converta para componente e não "melhore" o código.

2. Coloque o arquivo de forma que ele seja servido como uma página estática no endereço /diagnostico:
   - se o site for HTML estático, crie a pasta diagnostico/ na pasta de publicação e coloque o arquivo como diagnostico/index.html;
   - se o site usar framework (React, Vite, Next, Astro etc.), coloque em public/diagnostico/index.html, para ele ir como arquivo estático no build.

3. A página precisa ser totalmente independente do resto do site: sem o cabeçalho, o rodapé, o menu ou o CSS global da landing page. Ela tem o próprio visual.

4. Garanta que /diagnostico e /diagnostico/ abram o formulário, e que nenhum redirect existente (por exemplo uma regra de SPA do tipo "/* /index.html 200") capture esse endereço e mostre a página inicial no lugar.

5. Não altere nada nas outras páginas do site, especialmente a página inicial.

6. O arquivo tem um formulário oculto com o atributo data-netlify="true" e name="diagnostico". Mantenha esse trecho, para o Netlify Forms detectar o formulário no deploy. O arquivo também envia as respostas para um endereço do Google Apps Script (script.google.com). Não remova nem bloqueie isso.

Depois de publicar, confirme:
- se profvictorcollazo.com/diagnostico abre o formulário com fundo escuro e a logo TEAM COLLAZO no topo;
- se o formulário "diagnostico" aparece na aba Forms do painel do Netlify.
