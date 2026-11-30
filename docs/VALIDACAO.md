# Como validar

## 1. Automático

```powershell
.\compilar.cmd
```

```powershell
.\compilar.cmd Release
```

O script gera os exemplos, compila o exemplo com janela e compila e roda os testes em Win32 e Win64. Qualquer falha
encerra com erro. Para validar, o código de saída precisa ser **0**; o código 2 significa que os testes não rodaram
(veja o README sobre o DUnitX). Os testes não abrem janelas.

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
| Térmica | Imprimir o cupom e conferir largura, corte e acentos |
| Matricial | Comparar os bytes com arquivos de referência; no papel, quando houver o aparelho |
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

## 7. Antes de publicar uma versão

- [ ] `compilar.cmd` sem erros nem avisos novos, em Debug e Release
- [ ] Conferência visual feita
- [ ] `CHANGELOG.md` atualizado
- [ ] Nenhum dado real, caminho de máquina ou segredo nos arquivos
