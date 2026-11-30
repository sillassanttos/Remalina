# Como validar

## 1. Automático

```powershell
.\compilar.cmd
```

```powershell
.\compilar.cmd Release
```

O script gera os exemplos, compila os exemplos com janela e de impressão e compila e roda os testes em Win32 e Win64.
Qualquer falha encerra com erro. Para validar, o código de saída precisa ser **0**; o código 2 significa que os testes
não rodaram (veja o README sobre o DUnitX). Os testes não abrem janelas e **não imprimem**.

| Conjunto | O que garante |
|---|---|
| `testes/Testes.Relatorio.pas` | Regras da grade, cortes, eventos, alinhamento e medidas da página |
| `testes/Testes.PDF.pas` | Estrutura do arquivo, referências internas, acentos, compressão e saída determinística |
| `testes/Testes.Desenho.pas` | Regras comuns de desenho e o desenho em pixels, em um bitmap na memória |
| `testes/Testes.Preview.pas` | Navegação, zoom, ajustes, rolagem e nome do arquivo sugerido |
| `testes/Testes.Imagem.pas` | Leitura de PNG (todos os filtros, paleta, cinza, transparência, entrelaçado) e JPEG; imagens no PDF, no HTML e na tela |
| `testes/Testes.Faixas.pas` | Quebra de página, grupos em cinco níveis, repetição de cabeçalhos, totais e sumário |
| `testes/Testes.Saidas.pas` | Quebra por palavra, parágrafo, saídas TXT e HTML e ausência de memória acumulada |
| `testes/Testes.Codigos.pas` | Dígitos verificadores, barras de referência, conjuntos do Code 128 e o desenho dos códigos em todas as saídas |
| `testes/Testes.QRCode.pas` | Dados, correção de erros e símbolos de referência, capacidades da norma e as 40 versões |
| `testes/Testes.ESCPOS.pas` | Bytes de referência, páginas de código, linhas montadas, fontes, códigos, imagens de códigos e corte |
| `testes/Testes.ESCP.pas` | Bytes de referência, densidades, altura da folha, largura e o que fica de fora |
| `testes/Testes.Impressao.pas` | Configuração, posição na folha, trabalho do modo Windows em um bitmap e erros de envio |
| `testes/Testes.DANFE.NFCe.pas` | Leitura do XML, formatação, divisões do DANFE, contingência, tamanho do QR Code, larguras e saídas |
| `testes/Testes.DANFE.NFe.pas` | Alturas de letra e 12 linhas por polegada, leitura da NF-e, quadros, contingências, várias folhas, margens, textos dentro dos quadros e dígito verificador |

Os arquivos de referência ficam em `testes/referencias/*.hex`: bytes escritos à mão a partir da documentação dos
comandos, com um comentário por comando. Ao mudar um gerador, confira o comando na documentação antes de mudar a
referência.

Toda correção de defeito começa por um teste que falha.

## 2. Visual

Abra os PDFs de `exemplos\saida\` em pelo menos um leitor de PDF e no navegador, e confira:

- [ ] `listagem.pdf`: três páginas, "Página X de Y", faixas alternadas, totais alinhados
- [ ] `pedido.pdf`: caixas fechadas, colunas alinhadas aos títulos, nada encostando nas linhas
- [ ] `cupom.pdf`: altura ajustada aos itens, texto centralizado
- [ ] `estilos.pdf`: cinco densidades, estilos, três alinhamentos e traços duplos
- [ ] `catalogo.pdf`: três páginas, logotipo, descrições quebradas por palavra, cabeçalhos "(continuação)", totais por
  subcategoria e categoria e resumo no fim
- [ ] `codigos.pdf`: seis códigos de barras e dois QR Codes, todos lidos por um aparelho (veja a seção 6)
- [ ] `danfe-nfce.pdf` e `danfe-nfce-contingencia.pdf`: divisões na ordem do manual, QR Code centralizado e lido
  (veja a seção 8)
- [ ] `danfe-nfe.pdf` (uma folha) e `danfe-nfe-contingencia.pdf` (três folhas): quadros na ordem da NT 2026.010,
  nada cortado ou encostado nas linhas, códigos de barras lidos (veja a seção 9)
- [ ] Acentos corretos em todos

Nos arquivos `.html` e `.txt` da mesma pasta:

- [ ] HTML em dois navegadores igual ao PDF; na impressão (ou "salvar como PDF"), uma folha por página do relatório
- [ ] TXT com colunas e molduras alinhadas e acentos corretos

Na pré-visualização (`PreVisualizacaoRemalina.exe`), comparando cada relatório com o PDF dele:

- [ ] Mesmas posições, estilos, cores, fundos, linhas e quantidade de páginas, em "Página inteira" e em 100%
- [ ] Botões de navegação desabilitados nas pontas; número fora do intervalo leva à primeira ou à última página
- [ ] Zoom pelos botões e pelo teclado; "Largura" e "Página inteira" acompanham o tamanho da janela
- [ ] Rolagem pelas barras, pela roda e pelo teclado
- [ ] O PDF salvo pela janela é igual ao gerado pelo exemplo
- [ ] Nada é enviado à impressora

## 3. Por etapa futura

| Etapa | Conferência |
|---|---|
| NFC-e e NF-e | Somente XML de homologação ou fictício; nunca nota real no repositório |

## 4. Situação da pré-visualização (etapa 2)

Conferido em 28/11/2026, no Delphi 10.2, com a tela do Windows em 96 pontos por polegada (escala de 100%). A janela foi
operada por mensagens do Windows, sem mouse e teclado reais.

- As seis páginas dos quatro exemplos, em "Página inteira" (zoom de 83% nas páginas A4), e a primeira de cada um em
  100% foram comparadas com o PDF aberto pelo leitor do próprio Windows, no mesmo tamanho em pixels: todo traço de um
  lado tem correspondente no outro a no máximo 1 pixel. Em 100%, nas páginas A4, só a parte visível na tela foi
  comparada.
- Navegação, zoom, atalhos, rolagem por mensagens, `Esc`, tamanho mínimo e gravação do PDF (idêntico byte a byte ao do
  exemplo) funcionaram. A versão Win64 foi aberta e percorrida sem erro.
- Os PDFs dos exemplos continuam idênticos aos da etapa 1.

Ícones dos botões (conferido em 30/11/2026, Win32 Debug, em segundo plano): os dez botões da barra mostram o ícone, inclusive o zoom e os desativados (cinza); o ícone da janela é o R. Não há teste automático: a unit fica fora do projeto de testes, que não usa a VCL.

**Não verificado:** outras escalas de tela (125%, 150%) e troca de monitor com escalas diferentes; mouse e teclado
reais, inclusive arrastar a barra de rolagem; uso em programa de console; janela aberta sem ser modal; formulários com
milhares de linhas; Delphi mais novo que o 10.2; comparação com outros leitores de PDF.

## 5. Situação das saídas, imagens e faixas (etapa 3)

Conferido em 29/11/2026, no Delphi 10.2.

- `compilar.cmd` em Debug e Release, Win32 e Win64: 160 testes aprovados, sem avisos do compilador.
- Os PDFs dos quatro exemplos anteriores continuam idênticos aos da etapa 2.
- Os cinco exemplos em HTML foram impressos em PDF pelo Edge, sem janela, e comparados com o PDF da biblioteca pelo
  leitor do Windows (150% do tamanho em pontos): mesma quantidade de páginas e todo traço de um lado com correspondente
  no outro a no máximo 1 pixel. O catálogo também foi impresso pelo Chrome, onde só a quantidade de páginas foi
  conferida. Edge e Chrome usam o mesmo motor.
- O HTML do catálogo foi visto na tela por captura do Edge.
- As três páginas do catálogo na pré-visualização, em "Página inteira" (85%), conferem com o PDF a no máximo 1 pixel.
- Os arquivos TXT dos exemplos `pedido`, `estilos` e o começo do `catalogo` foram lidos e conferidos visualmente.

**Não verificado:** HTML em Firefox e Safari; impressão em papel; TXT em impressora ou em programas antigos; imagens
fotográficas grandes, JPEG progressivo e PNG gerados por outros programas além dos usados nos testes (VCL e GDI+);
pré-visualização de imagens em DLL.

## 6. Situação dos códigos de barras e QR Code (etapa 4)

Conferido em 30/11/2026, no Delphi 10.2.

- `compilar.cmd` em Debug e Release, Win32 e Win64: 209 testes aprovados, sem avisos do compilador.
- Conferência com o leitor e o codificador do ZXing 3.5.4 (código aberto, usado só nesta conferência, fora do
  repositório):
  - 3.009 códigos Code 128 e 400 de cada um dos outros quatro tipos, com dados variados, lidos sem erro; as barras de
    EAN-13, EAN-8 e ITF idênticas às do ZXing; o Code 128 com a mesma quantidade de símbolos do codificador compacto
    dele;
  - 1.280 QR Codes (40 versões e 4 níveis; numérico, alfanumérico, bytes e acentos) idênticos módulo a módulo e lidos
    sem erro. A escolha automática da máscara coincidiu em 508 de 640 casos: os critérios de pontuação diferem em
    detalhes, e todos foram lidos.
- Imagens do exemplo `codigos` (oito códigos), lidas pelo mesmo leitor:

| Origem e largura da página | Resultado |
|---|---|
| PDF pelo leitor do Windows, 1191, 1654 e 2480 pixels | 8 de 8 |
| HTML impresso em PDF pelo Edge, 794 pixels | 8 de 8 |
| Pré-visualização (desenho em bitmap), zoom de 83% e 150% | 8 de 8 |
| PDF em 794 e 1240 pixels, HTML na tela, pré-visualização em 75% e 100% | 7 de 8: falhou o ITF |
| Pré-visualização em 67% | 7 de 8: falhou um Code 128 |
| PDF em 595 pixels | 6 de 8: falharam os dois Code 128 |
| Pré-visualização em 50% | 4 de 8: falharam EAN-13, ITF e os dois Code 128 |

Os dois QR Codes foram lidos em todos os tamanhos. A falha do ITF em tamanhos intermediários se repetiu com barras
geradas pelo próprio ZXing em algumas larguras quebradas de módulo, em pixels: é uma limitação desse leitor, mas pode
aparecer em aplicativos que o usam.

**Leitura em aparelho:** confirmada em 30/11/2026 com o exemplo `codigos`. Os oito códigos foram lidos:

- [x] EAN-13: `2000000123455`
- [x] EAN-8: `20012342`
- [x] ITF: `12000000123452`
- [x] Code 39: `REMALINA-123`
- [x] Code 128: `Remalina 2026/000123`
- [x] Code 128 longo: `992601ABCDE000000000550010000001231000000010`
- [x] QR Code nível M: a frase com acentos escrita no fim da página
- [x] QR Code nível H: `REMALINA PEDIDO 000123`

Para repetir, abra `exemplos\saida\codigos.pdf` ou o exemplo na pré-visualização em 150% ou mais.

Não foram registrados o aparelho usado nem se a leitura foi na tela ou no papel.

**Não verificado:** leitura na tela e no papel como conferências separadas; leitor físico dedicado; impressão pela
biblioteca; HTML em Firefox e Safari; códigos coloridos. O GS1-128 não é atendido.

## 7. Situação da impressão (etapa 5)

Conferido em 30/11/2026, no Delphi 10.2.

**Em papel**, os três cupons de teste (`termica`, `imagem` e `windows`) foram enviados a uma Epson TM-T20 de 80 mm:

- os três saíram impressos, com as letras acentuadas visíveis;
- o celular leu o QR Code e os dois códigos de barras (EAN-13 e Code 128). Não foi registrado em quais cupons nem com
  qual aplicativo.

Com isso a etapa foi dada por concluída em 30/11/2026. Continuam em aberto os itens de "Não verificado", abaixo.

**Sem papel:**

- `compilar.cmd` em Debug e Release, Win32 e Win64: todos os testes aprovados, sem avisos do compilador.
- Os PDF, HTML e TXT dos seis exemplos anteriores continuam idênticos aos da etapa 4.
- Comandos ESC/P conferidos no *ESC/P Reference Manual* da Epson.
- ESC/POS: os códigos dos comandos, os números das páginas de código e os números das simbologias foram conferidos na
  referência rápida da Epson para a TM-T20II; as medidas (576 pontos, 48 e 64 colunas, 203 pontos por polegada), no
  guia técnico da linha TM-T20.
- Essa referência resumida não detalha as trocas de conjunto do Code 128 (`{A`, `{B`, `{C`, `{S`) nem os parâmetros
  do QR Code (`GS ( k`) e da imagem (`GS v 0`): para eles, a confirmação é a leitura no papel.
- Modo Windows: com as medidas informadas pelos drivers Epson TM-T (180 e 203 dpi), o cupom de teste sai em escala
  real. O desenho feito em bitmap com essas medidas teve os três códigos lidos pelo ZXing 3.5.4 (usado só nesta
  conferência, fora do repositório), assim como os três códigos enviados como imagem em ESC/POS.

**Não verificado:** na térmica, a régua inteira em uma linha, cada acento comparado com o PDF, estilos, caixas,
alinhamento, corte e o tamanho do cupom no modo Windows; a troca temporária de conjunto do Code 128 (`{S`), que o
cupom não usa; impressora matricial (não há aparelho); bobina de 58 mm; impressora a laser ou jato de tinta; papel A4
deitado; várias cópias em impressora real; envio por porta serial ou rede; drivers do tipo "v4".

### Roteiro de conferência na térmica de 80 mm

Gasta cerca de 20 cm de bobina por cupom. Na pasta do projeto:

```powershell
.\compilar.cmd
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe listar
```

Troque `NOME` pelo nome da fila que está ligada à impressora.

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir termica "NOME"
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir imagem "NOME"
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir windows "NOME"
```

Compare com `exemplos\saida\termica.pdf`.

**`termica` (ESC/POS, códigos pela impressora)**

- [ ] Largura: a régua de 48 dígitos sai inteira em **uma** linha, e "coluna 48 -->|" termina na borda direita (se a
  régua quebrar, a impressora pode estar no modo de 42 colunas)
- [ ] Acentos: as duas linhas de letras acentuadas iguais às do PDF, inclusive Ã, Õ e Ç
- [ ] Negrito, sublinhado, expandido e condensado distintos; esquerda, centro e direita alinhados
- [ ] Caixas fechadas, com as linhas verticais na mesma coluna; a caixa dupla com duas linhas
- [ ] Valores alinhados à direita
- [ ] EAN-13 lido: `2000000123455`
- [ ] Code 128 lido: `Remalina 123456`
- [ ] QR Code lido, com os acentos da frase
- [ ] Nenhum texto estranho antes, entre ou depois dos códigos
- [ ] Corte depois da linha dupla final, sem cortar o texto

**`imagem` (ESC/POS, códigos como imagem)**

- [ ] Os três códigos lidos, na mesma posição

**`windows` (driver)**

- [ ] Igual ao PDF, na largura inteira da bobina (com o driver de outra resolução, sai menor ou cortado)
- [ ] Os três códigos lidos
- [ ] Papel avançado e cortado conforme o driver

Para cada item com problema, anote o modelo, a forma de impressão e o que saiu. Uma foto ajuda; não a inclua no
repositório se mostrar algo além do cupom de teste.

## 8. Situação do DANFE NFC-e (etapa 6)

Implementado em 30/11/2026, no Delphi 10.2. **A etapa não está concluída:** falta conferir com XML de homologação.

**Documentos seguidos** (Portal Nacional da NF-e, lidos em 30/11/2026): Manual de Padrões do DANFE NFC-e e QR Code
6.0; Contingência off-line para NFC-e 2.0; NT 2025.001 v1.03; NT 2025.002 v1.53 (não altera o DANFE: anuncia as
mudanças para uma versão futura); NT 2026.004 v1.01; NT 2026.010 v1.00 (só NF-e); IT 2024.002 v1.11 e a tabela de
meios de pagamento publicada em 06/03/2026.

**Em papel** (30/11/2026): o exemplo fictício de emissão normal foi enviado uma vez em ESC/POS, com o QR Code
desenhado pela própria impressora, a uma Epson TM-T20 de 80 mm. A resposta à lista de conferência (corte, margens,
acentos, chave de acesso em uma linha, valores, tamanho do QR Code e leitura dele pelo celular) foi "saiu certo". Não
foram registrados o resultado item por item, a medida do QR Code nem o aparelho usado.

**Conferido, só com XML fictício:**

- `compilar.cmd` em Debug e Release, Win32 e Win64: todos os testes aprovados, sem avisos do compilador.
- XML dos dois exemplos validado contra o esquema da NF-e (pacote PL 010h, fora do repositório), com uma assinatura
  sem valor acrescentada só para a validação: os únicos apontamentos são os valores fictícios `cUF` 00 e `UF` XX.
- PDF dos dois exemplos e HTML do exemplo normal comparados a olho com as figuras do manual.
- O exemplo de contingência aberto na pré-visualização, em "Página inteira" (83%), com o mesmo conteúdo do PDF.
- QR Code lido pelo ZXing 3.5.4 (usado só nesta conferência, fora do repositório):

| Origem | Exemplo normal | Contingência |
|---|---|---|
| HTML capturado pelo Edge, 1.260 pixels | lido | lido |
| Desenho do Windows (como na pré-visualização) a 203 dpi | lido | lido |
| Imagem enviada em ESC/POS | lido | lido |
| PDF pelo leitor do Windows, 567 pixels de largura | lido | **não lido** (cerca de 3,2 pixels por módulo) |
| PDF pelo leitor do Windows, 850, 1.134 e 1.500 pixels | não testado | lido |

**Escolhas em pontos que o manual não define.** Confira se servem ao seu estado:

- QR Code sempre centralizado (o manual também permite na lateral).
- Nota de contingência já autorizada: sem "Pendente de autorização" e com o protocolo.
- "Valor a Pagar" também quando o valor da nota difere do total sem desconto nem acréscimo.
- "Valor total" é a soma de produtos e serviços do XML.
- Datas no fuso da data de emissão.
- Com `vNFTot` (reforma tributária) diferente de `vNF`, sai o `vNF`, com aviso.
- A mensagem da SEFAZ no protocolo (`xMsg`) é impressa.

**Não atendido:** contingência EPEC; papel A4; logotipo; QR Code na lateral; desconto e frete por item; mensagens
próprias depois do DANFE; situação de cancelamento; verificação da assinatura.

**Não verificado:** XML de homologação ou de qualquer emissor real; regras e endereços de cada estado; em papel, o
cupom de contingência, as formas `imagem` e `windows` e a bobina de 58 mm; QR Code de homologação abrindo a consulta;
leitura do QR Code na tela; HTML em outros navegadores.

### Roteiro de conferência com XML de homologação

Guarde o XML em `local\nfce\`, que não vai para o repositório. Não use nota de produção.

```powershell
.\compilar.cmd
```

Troque `nota.xml` pelo nome do arquivo. Nada é impresso:

```powershell
.\bin\Win32\Debug\ExemplosRemalina.exe danfe local\nfce\nota.xml local\nfce\saida
```

Abra `local\nfce\saida\danfe.pdf` e compare com o XML e com o DANFE do sistema que emitiu a nota:

- [ ] Nenhum aviso estranho na tela
- [ ] CNPJ, razão social e endereço do emitente
- [ ] Todos os itens, com código, descrição, quantidade, unidade, valor unitário e total
- [ ] Quantidade de itens, valor total, desconto, acréscimos e valor a pagar
- [ ] Formas de pagamento, valores e troco
- [ ] Endereço de consulta e chave de acesso (11 blocos)
- [ ] Consumidor, ou "CONSUMIDOR NÃO IDENTIFICADO"
- [ ] Número, série, data de emissão, protocolo e data de autorização, no horário local
- [ ] "EMITIDA EM AMBIENTE DE HOMOLOGAÇÃO – SEM VALOR FISCAL"
- [ ] Informações complementares e tributos
- [ ] QR Code lido pelo celular, abrindo a consulta de homologação da mesma nota
- [ ] Se houver, uma nota em contingência: aviso nos dois lugares, sem protocolo, e a segunda via

Na térmica (cada envio gasta bobina). Veja o nome da fila com `ImpressaoRemalina.exe listar`:

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe local\nfce\nota.xml escpos "NOME"
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe local\nfce\nota.xml imagem "NOME"
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe local\nfce\nota.xml windows "NOME"
```

- [ ] Nada cortado nem deslocado, e margem branca dos dois lados
- [ ] Acentos corretos
- [ ] Chave de acesso inteira em uma linha (80 mm)
- [ ] QR Code com pelo menos 22 mm de lado, sem a margem, e lido nos três envios
- [ ] Corte depois da última linha

**Sem XML de homologação**, o exemplo fictício serve para conferir o papel, mas **não conclui a etapa**. O QR Code
dele aponta para um endereço `.invalid`, que não existe: basta o celular mostrar esse endereço.

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir danfe "NOME"
```

As outras formas são `danfe-imagem` e `danfe-windows`.

## 9. Situação do DANFE da NF-e (etapa 7)

Implementado em 30/11/2026, no Delphi 10.2, só em A4 retrato. **A etapa não está concluída:** falta conferir com XML
de homologação e em papel.

**Documentos seguidos** (Portal Nacional da NF-e, lidos em 30/11/2026): NT 2026.010 v1.00; MOC 7.0, Visão Geral e
Anexos I, II e III; NT 2025.002 v1.53; NT 2026.004 v1.01; NT Conjunta 2025.001. A NT 2026.010 mantinha a produção em
01/12/2026: o aviso de 13/11/2026, que adiou outras notas, não a cita.

**Conferido, só com XML fictício:**

- `compilar.cmd` em Debug e Release, Win32 e Win64: todos os testes aprovados, sem avisos do compilador.
- Os arquivos de exemplo anteriores continuam idênticos, byte a byte, aos da etapa 6.
- XML dos dois exemplos validado contra o esquema da NF-e (pacote PL 010h, fora do repositório), com uma assinatura
  sem valor acrescentada só para a validação: os únicos apontamentos são os valores fictícios `cUF` 00 e `UF` XX.
- PDF comparado a olho com o modelo vertical da NT 2026.010. O desenho do Windows (o da pré-visualização e o da
  impressão) e o HTML, capturado pelo Edge, foram vistos com o mesmo conteúdo.
- Janela de pré-visualização (Win32, Debug, tela a 96 pontos por polegada), com os dois exemplos: "Página inteira",
  "Largura", 100% e zoom do mínimo (10%) ao máximo (400%); nas três folhas da contingência, os quatro botões de
  navegação, o campo de número da folha (também com valores fora do intervalo), Home, End, Page Up, Page Down e a
  rolagem pela roda; fechamento por Esc. A primeira folha da nota normal em 100% mostra o mesmo conteúdo, nas mesmas
  posições, que o PDF. "Salvar PDF..." gravou, na nota em contingência, um arquivo idêntico ao do exemplo.
- A linha de corte do canhoto quase não aparecia na tela: eram hífens cinza em 5 pontos. Passou a ser desenhada com
  traços cinza, e foi vista na pré-visualização em "Página inteira" e em 100% e no PDF; no TXT sai como `-- -- --`. Dos
  arquivos de exemplo, só os do DANFE da NF-e mudaram.
- Códigos lidos pelo ZXing 3.5.4 (usado só nesta conferência, fora do repositório): chave de acesso, "Dados da
  NF-e" e um QR Code de teste.

| Origem | Códigos lidos |
|---|---|
| Desenho do Windows a 203 e a 300 dpi | 10 de 10 |
| PDF pelo leitor do Windows, 1.700 pixels de largura | 10 de 10 |
| PDF pelo leitor do Windows, 1.240 pixels de largura | 9 de 10: não leu a chave com letras |
| Desenho do Windows a 150 dpi | 4 de 10: a chave de acesso não leu |
| Desenho do Windows a 96 dpi (tela) | 1 de 10 |

As duas últimas linhas são resoluções de tela: não use uma imagem de baixa resolução para ler o código.

**Chave com CNPJ alfanumérico.** O código alterna os conjuntos A e C e fica mais denso. No pior caso testado (doze
letras), a barra mais fina tem 0,21 mm: acima do mínimo de 0,02 cm do manual, mas abaixo dos 0,25 mm em que a
biblioteca avisa, e o aviso aparece em `Rel.Avisos`. A NT Conjunta 2025.001 cita largura mínima de 11,5 cm, calculada
para uma chave toda no conjunto A; aqui o código tem cerca de 8 cm, como o quadro do modelo da NT 2026.010.

**Escolhas em pontos que os documentos não definem ou em que divergem.** Confira se servem:

- Fonte Courier (o Anexo II pede Times New Roman ou Courier New), com campos em 7 pontos e 17 caracteres por
  polegada, itens em 6 e títulos das colunas em 5.
- O modelo da NT 2026.010 não tem coluna de código do produto, que o Anexo II exige: código, NCM e classificação
  tributária saem na coluna da descrição.
- Os campos facultativos aparecem só quando há dado (fileiras de FCP, DIFAL e monofasia só com valor).
- A NT não prevê no item o ICMS-ST nem o desconto: o desconto sai na descrição; o ICMS-ST do item não é impresso.
- Contingência: o aviso vai no alto das informações complementares.
- A mensagem da SEFAZ no protocolo (`xMsg`) vai para as informações complementares.
- Contingência FS já autorizada: o código "Dados da NF-e" continua, e o protocolo vai para as informações
  complementares.

**Não atendido:** paisagem; DANFE Simplificado; logotipo; local de retirada e de entrega (há aviso); `vNFTot`;
informações de `obsCont`; verso da folha; situação de cancelamento; verificação da assinatura.

**Não verificado:** XML de homologação ou de qualquer emissor real; impressão em papel; leitura por leitor de mão;
formulário de segurança; exigências de cada estado; na pré-visualização, os atalhos com Ctrl, a roda com Ctrl ou
Shift e outras escalas de tela; HTML em outros navegadores.

### Roteiro de conferência com XML de homologação

Guarde o XML em `local\nfe\`, que não vai para o repositório. Não use nota de produção.

```powershell
.\compilar.cmd
```

Troque `nota.xml` pelo nome do arquivo. Nada é impresso:

```powershell
.\bin\Win32\Debug\ExemplosRemalina.exe danfe local\nfe\nota.xml local\nfe\saida
```

Abra `local\nfe\saida\danfe.pdf` e compare com o XML e com o DANFE do sistema que emitiu a nota:

- [ ] Nenhum aviso estranho na tela
- [ ] Emitente, inscrições, CNPJ, regime tributário, natureza da operação
- [ ] Chave de acesso, protocolo e data de autorização no horário local
- [ ] Destinatário, datas e hora de saída
- [ ] Fatura e duplicatas
- [ ] Totais dos produtos, ICMS, IPI, IBS, CBS e Imposto Seletivo
- [ ] Transportador e volumes
- [ ] Todos os itens, com bases, alíquotas e valores de cada tributo
- [ ] Informações complementares inteiras, e "SEM VALOR FISCAL"
- [ ] Em notas longas, a numeração das folhas e nenhum item perdido

Para o papel, veja o nome da impressora com `ImpressaoRemalina.exe listar` (cada envio gasta folha):

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe local\nfe\nota.xml windows "NOME"
```

Sem XML de homologação, `imprimir danfe-nfe "NOME"` imprime o exemplo fictício, o que serve para conferir o papel,
mas **não conclui a etapa**.

- [ ] Nada cortado nas bordas, em tamanho real
- [ ] Letras pequenas legíveis e acentos corretos
- [ ] Código de barras lido na folha impressa

## 10. Antes de publicar uma versão

- [ ] `compilar.cmd` sem erros nem avisos novos, em Debug e Release
- [ ] Conferência visual feita
- [ ] `CHANGELOG.md` atualizado
- [ ] Nenhum dado real, caminho de máquina ou segredo nos arquivos
