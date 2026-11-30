# Guia de uso

## A grade

A página é uma grade. Linhas e colunas **começam em 1**.

```pascal
Rel.ConfigurarPagina(Linhas, Colunas, Densidade, Entrelinha, Papel, Orientacao);
```

| Parâmetro | Valores | Padrão |
|---|---|---|
| Linhas, Colunas | tamanho da grade | 66 x 80 |
| Densidade | `cpp10`, `cpp12`, `cpp15`, `cpp17`, `cpp20` (caracteres por polegada) | `cpp10` |
| Entrelinha | `lpp6`, `lpp8`, `lpp12` (linhas por polegada) | `lpp6` |
| Papel | `paFormulario` (tamanho da grade), `paA4`, `paCarta` | `paFormulario` |
| Orientacao | `orRetrato`, `orPaisagem` (só para A4 e carta) | `orRetrato` |

Em A4 e carta, a grade é centralizada na largura e **reduzida** se não couber. Ela nunca é ampliada.

Combinações comuns:

| Uso | Linhas x colunas | Densidade |
|---|---|---|
| Relatório de 80 colunas | 66 x 80 | `cpp10` |
| Relatório de 96 colunas | 66 x 96 | `cpp12` |
| Relatório de 137 colunas | 66 x 137 | `cpp17` |
| Bobina de 80 mm | altura livre x 48 | `cpp17` |

## Ciclo de vida

1. `Create`
2. `ConfigurarPagina` (opcional, antes de `Iniciar`)
3. `Iniciar` abre a primeira página
4. Comandos de desenho; `NovaPagina` quando precisar
5. `ExportarPDF`, `ExportarHTML`, `ExportarTXT` (ou os `Salvar...` correspondentes), `PreVisualizar` e
   [`Imprimir`](#impressão) (chamam `Finalizar` sozinhos)
6. `Free`

`Iniciar` pode ser chamado de novo para montar outro relatório com o mesmo objeto.

## Comandos

| Método | O que faz |
|---|---|
| `Texto(Linha, Coluna, Texto, Estilos, Cor)` | Começa na coluna |
| `TextoDireita(Linha, ColunaFinal, ...)` | Termina no fim da coluna |
| `TextoCentralizado(Linha, ColunaInicial, ColunaFinal, ...)` | Centralizado no intervalo |
| `Valor(Linha, ColunaFinal, Numero, Mascara, Estilos, Cor)` | Formato `1.234,56`, à direita |
| `LinhaHorizontal(Linha, ColunaInicial, ColunaFinal, Traco, Cor)` | `trSimples` ou `trDuplo` |
| `LinhaVertical(Coluna, LinhaInicial, LinhaFinal, Traco, Cor)` | Idem |
| `Caixa(Linha1, Coluna1, Linha2, Coluna2, Traco, Cor)` | Moldura |
| `Preencher(Linha1, Coluna1, Linha2, Coluna2, Cor)` | Fundo, sempre atrás do resto |
| `Imagem(Linha1, Coluna1, Linha2, Coluna2, Arquivo, Ajuste)` | PNG ou JPEG [dentro das células](#imagens) |
| `Paragrafo(Linha, ColunaInicial, ColunaFinal, Texto, ...)` | Texto com [quebra por palavra](#quebra-de-texto) |
| `CodigoDeBarras(Linha1, Coluna1, Linha2, Coluna2, Simbologia, Dados, MostrarTexto, Cor)` | [Código de barras](#códigos-de-barras-e-qr-code) |
| `QRCode(Linha1, Coluna1, Linha2, Coluna2, Dados, Nivel, Cor)` | [QR Code](#códigos-de-barras-e-qr-code) |

Linhas e caixas passam pelo **centro** das células, então um texto na coluna seguinte não encosta nelas. O fundo cobre
as células inteiras.

### Estilos

`esNegrito`, `esItalico`, `esSublinhado`, `esExpandido` (dobra a largura) e `es10cpp` a `es20cpp`, que trocam a
densidade apenas daquele texto. A **posição** continua sendo medida nas colunas da página.

`es5pt`, `es6pt`, `es7pt`, `es8pt`, `es10pt` e `es12pt` trocam a **altura** da letra, em pontos; com várias, vale a
menor. Sem elas, a altura segue a entrelinha: 11 pontos em `lpp6`, 8,5 em `lpp8` e 6 em `lpp12`. A linha de base
continua na mesma linha da grade, então uma letra mais alta que a linha avança sobre a de cima: deixe o espaço.
`lpp12` e as alturas servem a formulários desenhados, como o DANFE. Valem no PDF, no HTML, na tela e na impressora
do Windows; o TXT as ignora, e o ESC/P e o ESC/POS ignoram as alturas e **recusam** `lpp12`.

### Cores

Formato `$RRGGBB`. Há constantes: `corPreto`, `corBranco`, `corCinza`, `corCinzaClaro`, `corVermelho`, `corVerde`,
`corAzul`.

## Imagens

```pascal
// Das linhas 1 a 4 e colunas 1 a 8, mantendo a proporção.
Rel.Imagem(1, 1, 4, 8, 'logo.png');
// Ocupando a área inteira, a partir de um conteúdo que já está na memória.
Rel.Imagem(10, 1, 20, 40, Bytes, aiEsticar);
```

- Formatos: PNG (com ou sem transparência) e JPEG em RGB ou tons de cinza. JPEG em CMYK não é aceito.
- `aiProporcional` (padrão) mantém a proporção e centraliza a imagem na área; `aiEsticar` ocupa a área toda.
- A mesma imagem usada em várias páginas é gravada uma vez só no PDF e no HTML.
- O caminho do arquivo é lido na hora da chamada. Arquivo ausente ou inválido gera erro.
- A orientação gravada por câmeras no JPEG (EXIF) não é tratada: salve a imagem já na posição certa.
- Limite de 25 milhões de pixels por imagem.
- Dentro de uma DLL, o programa precisa iniciar o GDI+ para a pré-visualização desenhar imagens.

## Quebra de texto

`Paragrafo` escreve o texto entre duas colunas, uma linha da grade para cada linha de texto, sem partir palavras. Só uma
palavra maior que a linha é partida. Ele devolve quantas linhas usou.

```pascal
Usadas := Rel.Paragrafo(10, 5, 60, Observacao, [esItalico], corPreto, alinEsquerda);
```

O último parâmetro limita a quantidade de linhas. O que passar dele, ou do fim da página, é cortado e registrado em
`Rel.Avisos`. Para saber a altura antes de escrever:

```pascal
Altura := Length(Rel.QuebrarParagrafo(5, 60, Observacao, [esItalico]));
```

Quebras de linha do texto são mantidas; espaços repetidos e os do começo das linhas são descartados. Os estilos contam:
um texto condensado tem mais caracteres por linha, e um expandido, menos.

## Códigos de barras e QR Code

```pascal
// Linhas 7 a 12 e colunas 1 a 32, com o texto legível na última linha.
Rel.CodigoDeBarras(7, 1, 12, 32, sbEAN13, '200000012345');
// Sem o texto legível, em azul.
Rel.CodigoDeBarras(14, 1, 17, 80, sbCode128, 'REMALINA 2026/000123', False, corAzul);
// QR Code no maior quadrado que couber na área, nível M.
Rel.QRCode(20, 1, 32, 26, 'REMALINA PEDIDO 000123');
```

| Simbologia | Dados aceitos | Observações |
|---|---|---|
| `sbEAN13` | 12 dígitos, ou 13 com o verificador | O verificador é calculado ou conferido |
| `sbEAN8` | 7 dígitos, ou 8 com o verificador | Idem |
| `sbITF` | quantidade par de dígitos | Nenhum verificador é acrescentado; no ITF-14, use `DigitoVerificadorGS1` |
| `sbCode39` | `A` a `Z` maiúsculas, dígitos, espaço e `- . $ / + %` | Sem dígito verificador |
| `sbCode128` | ASCII de 0 a 127 (sem acentos) | Alterna sozinho os conjuntos A, B e C com o menor número de símbolos; maiúsculas e dígitos usam A e C |

O Code 128 não envia FNC1, então o GS1-128 ainda não é atendido.

Os dados são conferidos na hora da chamada. Dado que não serve gera `ERemalina`; nada é alterado em silêncio.

### Área e tamanho

- A área **inclui as margens em branco** que o leitor exige (EAN-13: 11 módulos à esquerda e 7 à direita; EAN-8: 7 de
  cada lado; os demais códigos de barras: 10 de cada lado; QR Code: 4 em toda a volta). Um *módulo* é a barra mais fina,
  ou o quadradinho do QR Code.
- A largura da área define a largura do módulo: o código de barras ocupa toda a largura. O QR Code é quadrado, usa o
  menor lado da área e fica centralizado.
- Com texto legível (padrão), ele ocupa a última linha da área, centralizado, e as barras ficam acima; a área precisa
  de pelo menos duas linhas. Um texto mais largo que o código é condensado. No EAN, o texto não é repartido entre as
  barras como nas embalagens.
- Módulo menor que **0,25 mm** (barras) ou **0,33 mm** (QR Code) no papel é anotado em `Rel.Avisos`. A redução em A4 e
  carta entra na conta.
- A biblioteca não pinta o fundo: deixe a área em branco e use uma cor escura.

### QR Code

- Níveis de correção de erros `qrL`, `qrM` (padrão), `qrQ` e `qrH`. Quanto maior o nível, mais resistente e maior o
  símbolo.
- A versão (tamanho) é a menor que comporta os dados, de 1 a 40.
- Os dados vão em um só segmento: numérico, alfanumérico (maiúsculas, dígitos, espaço e `$ % * + - . / :`) ou bytes em
  UTF-8. Quando há acentos, o símbolo declara o UTF-8.
- Máximo no nível L: 7.089 dígitos, 4.296 caracteres alfanuméricos ou 2.953 bytes. Na prática, símbolos grandes pedem
  áreas grandes.

### Em cada saída

| Saída | Resultado |
|---|---|
| PDF, HTML e pré-visualização | Barras e módulos desenhados como retângulos, nas mesmas posições |
| TXT | Só o texto legível do código de barras, centralizado nas colunas dele, na última linha da área. O QR Code e o código sem texto não aparecem e são anotados em `TExportadorTXT.Avisos` |
| Impressora do Windows | Como no PDF |
| ESC/POS | Comandos próprios da impressora ou imagem; veja [ESC/POS](#escpos-impressora-térmica) |
| ESC/P | Como no TXT |

Para ler um código **na tela**, use a pré-visualização em 150% ou mais: com menos zoom as barras finas ficam
com poucos pixels e a leitura pode falhar.

As units `Remalina.Codigos` (`CodificarBarras`, `DigitoVerificadorGS1`) e `Remalina.QRCode` (`GerarQRCode`) também podem
ser usadas sozinhas, para desenhar os códigos por outro meio.

## Faixas, grupos e totais

A unit `Remalina.Faixas` cuida da quebra de página. Você diz a altura de cada bloco e como desenhá-lo; ela escolhe a
linha, abre páginas, repete os cabeçalhos e soma os totais.

```pascal
uses
  Remalina.Tipos, Remalina.Relatorio, Remalina.Faixas;

function Titulo: TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.Texto(AFaixa.Linha, 1, 'VENDAS', [esNegrito]);
      AFaixa.Relatorio.TextoDireita(AFaixa.Linha, 80, 'Página {pagina} de {paginas}');
    end;
end;

function Grupo(const ANome: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    var
      Texto: string;
    begin
      Texto := ANome;
      if AFaixa.Continuacao then
        Texto := Texto + ' (continuação)';
      AFaixa.Relatorio.Texto(AFaixa.Linha, 1, Texto, [esNegrito]);
    end;
end;

function Item(const ADescricao: string; AValor: Currency): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.Texto(AFaixa.Linha, 3, ADescricao);
      AFaixa.Relatorio.Valor(AFaixa.Linha, 80, AValor);
    end;
end;

function Total(AFaixas: TFaixas; const ARotulo: string): TDesenhoFaixa;
begin
  Result :=
    procedure(const AFaixa: TFaixa)
    begin
      AFaixa.Relatorio.Texto(AFaixa.Linha, 3, ARotulo, [esNegrito]);
      AFaixa.Relatorio.Valor(AFaixa.Linha, 80, AFaixas.Total('valor'), '#,##0.00', [esNegrito]);
    end;
end;

procedure Montar(ARel: TRemalina);
var
  Faixas: TFaixas;
  I: Integer;
begin
  ARel.ConfigurarPagina(66, 80, cpp10, lpp6, paA4);
  Faixas := TFaixas.Create(ARel);
  try
    Faixas.CabecalhoDePagina(2, Titulo());
    Faixas.Sumario(1, Total(Faixas, 'Total geral'));
    Faixas.Iniciar;

    Faixas.AbrirGrupo(1, Grupo('Região Norte'), 1, Total(Faixas, 'Total da região'));
    for I := 1 to 100 do
    begin
      Faixas.Detalhe(1, Item('Venda ' + IntToStr(I), I * 10));
      Faixas.Somar('valor', I * 10);
    end;
    Faixas.FecharGrupo;

    Faixas.Finalizar;
  finally
    Faixas.Free;
  end;
end;
```

Um desenho que depende de um valor (nome do grupo, dados do item) deve vir de uma função que recebe o valor, como acima:
assim cada faixa guarda o seu.

| Método | O que faz |
|---|---|
| `CabecalhoDePagina(Altura, Desenho)` | Faixa no alto de todas as páginas (antes de `Iniciar`) |
| `RodapeDePagina(Altura, Desenho)` | Faixa nas últimas linhas de todas as páginas (antes de `Iniciar`) |
| `Sumario(Altura, Desenho)` | Resumo depois do último grupo |
| `Iniciar` | Inicia o relatório e a primeira página |
| `AbrirGrupo(Altura, Cabecalho, AlturaRodape, Rodape, Repetir)` | Abre um grupo dentro do atual, em quantos níveis quiser |
| `Detalhe(Altura, Desenho)` | Escreve um bloco, passando de página se ele não couber |
| `Espaco(Linhas)` | Linhas em branco, que não passam para a página seguinte |
| `Somar(Nome, Valor)` | Soma no total geral e no de todos os grupos abertos |
| `Total(Nome)`, `TotalGeral(Nome)` | Total do grupo atual (no rodapé, o que está sendo fechado) e o geral |
| `FecharGrupo` | Escreve o rodapé do grupo e o encerra |
| `NovaPagina` | Força a passagem de página |
| `Finalizar` | Fecha os grupos abertos, escreve o sumário e finaliza o relatório |
| `Linha`, `LinhasLivres`, `Nivel` | Próxima linha, espaço restante e quantidade de grupos abertos |

Regras:

- O cabeçalho de um grupo só é escrito junto com a primeira faixa dele, então não fica sozinho no pé da página.
- Em uma página nova, os cabeçalhos dos grupos abertos voltam, com `AFaixa.Continuacao` verdadeiro.
- O rodapé de um grupo pode passar sozinho para a página seguinte, abaixo dos cabeçalhos repetidos.
- Uma faixa não é dividida entre páginas. Se for maior que o espaço de uma página, há erro.
- Dentro de um desenho, só escreva no relatório: não coloque faixas, abra grupos ou troque de página.
- Os nomes dos totais não diferenciam maiúsculas de minúsculas. Os valores são `Currency` (quatro casas).
- Use `CabecalhoDePagina` e `RodapeDePagina` no lugar de `AoIniciarPagina` e `AoEncerrarPagina`.
- Chame `Faixas.Finalizar` **antes** de exportar e libere o objeto de faixas antes do relatório.

## HTML

```pascal
Rel.ExportarHTML('relatorio.html');
```

Gera um único arquivo, sem scripts nem arquivos externos, com as imagens embutidas. Cada página é um desenho SVG com as
mesmas posições do PDF, então o texto pode ser selecionado e copiado. Ao imprimir pelo navegador, cada página do
relatório ocupa uma folha: escolha o papel do relatório, escala de 100% e sem cabeçalhos do navegador. A classe é
`TExportadorHTML` (`Remalina.Saida.HTML`).

A fonte usada é a Courier New (ou outra de largura fixa); a largura de cada texto é fixada no arquivo.

## TXT

```pascal
Rel.ExportarTXT('relatorio.txt');
```

Cada linha da grade vira uma linha do arquivo e cada coluna, um caractere. Para escolher as opções:

```pascal
Exportador := TExportadorTXT.Create; // Remalina.Saida.TXT
try
  Rel.Finalizar;
  Exportador.Moldura := mtGrafica;
  Exportador.SalvarEmArquivo(Rel.Documento, 'relatorio.txt');
finally
  Exportador.Free;
end;
```

| Propriedade | Valores | Padrão |
|---|---|---|
| `Moldura` | `mtSimples` (`- = \| +`), `mtGrafica` (caracteres de caixa do Unicode), `mtNenhuma` | `mtSimples` |
| `Codificacao` | `ctUTF8`, `ctWindows1252` (nela a moldura gráfica vira simples) | `ctUTF8` |
| `SepararPaginas` | caractere de nova página (*form feed*) entre as páginas; desligado, cada página tem todas as linhas | ligado |

Negrito, cores, fundos e imagens não aparecem; dos [códigos](#códigos-de-barras-e-qr-code), só o texto
legível. Os textos mantêm o alinhamento nas colunas. Um texto condensado ocupa
mais colunas no TXT que no PDF: se encostar no seguinte, o seguinte vai para a direita e o caso é anotado em
`Exportador.Avisos`. Nenhum texto é cortado, então uma linha pode passar da largura da grade.

Para impressora matricial, use o [ESC/P](#escp-impressora-matricial), que mantém densidades, estilos e posições.

## Cabeçalho e rodapé por eventos

Sem faixas, o controle é seu:

```pascal
procedure TMeuRelatorio.Cabecalho(ARelatorio: TRemalina; ANumeroPagina: Integer);
begin
  ARelatorio.Texto(1, 1, 'Meu relatório');
  ARelatorio.TextoDireita(1, 80, 'Página {pagina} de {paginas}');
end;

// ...
Rel.AoIniciarPagina := Cabecalho;
Rel.AoEncerrarPagina := Rodape;
```

`{pagina}` e `{paginas}` são trocados na geração da saída. Dentro dos eventos não é permitido chamar `Iniciar`,
`NovaPagina` ou `Finalizar`.

A quebra de página é decisão do seu código: controle a linha atual e chame `NovaPagina`. Para não fazer isso à mão,
use as [faixas](#faixas-grupos-e-totais).

## Pré-visualização

Disponível para programas VCL, na unit `Remalina.Preview`. A janela é criada por código: não há pacote nem componente
para instalar.

```pascal
uses
  Remalina.Relatorio, Remalina.Preview;

// ... depois de montar o relatório:
PreVisualizar(Rel);
```

`PreVisualizar` finaliza o relatório, abre a janela e só volta quando ela é fechada. Há uma versão que recebe um
`TDocumento`. Depois dela o relatório continua disponível, por exemplo para `ExportarPDF`.

| Ação | Botão | Teclado e mouse |
|---|---|---|
| Primeira e última página | `«` `»` | `Home` e `End` |
| Página anterior e próxima | `‹` `›` | `Ctrl+Page Up` e `Ctrl+Page Down` |
| Ir para uma página | campo "Página" | digite o número e tecle `Enter` |
| Diminuir e aumentar o zoom (10% a 400%) | `−` `+` | `Ctrl+menos`, `Ctrl+mais` ou `Ctrl+roda do mouse` |
| Tamanho real | `100%` | `Ctrl+1` |
| Largura da página | `Largura` | `Ctrl+2` |
| Página inteira (como a janela abre) | `Página inteira` | `Ctrl+0` |
| Rolar | barras de rolagem | roda do mouse (`Shift` rola na horizontal), setas |
| Rolar uma tela e passar de página | | `Page Up` e `Page Down` |
| Salvar em PDF | `Salvar PDF...` | `Ctrl+S` |
| Fechar | | `Esc` |

Os modos "Largura" e "Página inteira" se ajustam de novo quando a janela muda de tamanho. O PDF salvo pela janela é
igual ao de `ExportarPDF`. **A janela não imprime**: chame [`Imprimir`](#impressão) no seu programa.

### Tela e PDF

Com zoom abaixo de 100%, o negrito pode ficar pouco destacado, na tela e também em leitores de PDF.

As duas saídas leem o mesmo documento e seguem as mesmas regras de desenho (`Remalina.Desenho`). Pequenas diferenças
são esperadas:

- a tela usa a fonte Courier New do Windows, com as mesmas larguras da Courier do PDF;
- a tela alinha textos e linhas a pixels inteiros, então com pouco zoom o espaçamento entre letras pode parecer
  irregular;
- com zoom baixo, as duas linhas do traço duplo são afastadas o suficiente para continuarem separadas.

## Impressão

Nada é impresso sozinho: só `Imprimir` e `EnviarParaImpressora` criam trabalhos de impressão. São três formas:

| Modo | Para | Como sai | Unit do gerador |
|---|---|---|---|
| `imWindows` | Qualquer impressora com driver (laser, jato de tinta, térmica) | Desenho igual ao da tela e do PDF | `Remalina.Saida.GDI` |
| `imESCPOS` | Térmica de cupom compatível com ESC/POS | Texto com as fontes da impressora; rápido | `Remalina.Saida.ESCPOS` |
| `imESCP` | Matricial compatível com ESC/P (padrão Epson) | Texto nas densidades da impressora | `Remalina.Saida.ESCP` |

```pascal
uses
  Remalina.Impressao, Remalina.Impressao.Windows;

Config := TConfiguracaoDeImpressao.Create;
Avisos := TStringList.Create;
try
  Config.Modo := imESCPOS;
  Config.Impressora := 'Nome da impressora';
  Config.Copias := 2;
  Imprimir(Rel, Config, Avisos); // finaliza o relatório e envia
  // Avisos: o que não pôde sair como no relatório.
finally
  Avisos.Free;
  Config.Free;
end;
```

`ListarImpressoras` e `ImpressoraPadrao` ajudam a montar a escolha no seu programa; a biblioteca não tem janela de
configuração. Nos modos ESC/POS e ESC/P o nome da impressora é **obrigatório**, porque comandos mandados à impressora
errada saem como lixo. No modo Windows, o nome vazio usa a impressora padrão.

### Configuração

| Propriedade | Vale em | Padrão |
|---|---|---|
| `Modo`, `Impressora` | todos | `imWindows`, vazio |
| `NomeDoTrabalho` | todos | o título do relatório |
| `Copias` (1 a 999) | todos | 1; cada cópia é o relatório inteiro, na ordem |
| `PaginaInicial`, `PaginaFinal` | todos | 0, que é o começo e o fim |
| `Ajuste` | Windows | `apReduzirSePreciso` |
| `PaginaDeCodigo` | ESC/POS e ESC/P | `pcPC850`; também `pcPC860` e, só em ESC/POS, `pcPC858` e `pcWPC1252` |
| `Moldura` | ESC/POS e ESC/P | `miGrafica`; `miSimples` usa `- = \| +` |
| `LarguraEmPontos` | ESC/POS | 576 (80 mm) |
| `PontosPorPolegada` | ESC/POS | 203; 180 em modelos mais antigos |
| `Corte` | ESC/POS | `crParcial`; `crTotal` e `crNenhum` |
| `CortarCadaPagina` | ESC/POS | desligado: um corte no fim |
| `Codigos` | ESC/POS | `mcDaImpressora`; `mcImagem` |
| `EspacamentoDeLinha` | ESC/POS | 0: segue as linhas por polegada do relatório |
| `AvancoFinal` | ESC/POS | 0 linhas antes do corte |
| `LarguraEmPolegadas` | ESC/P | 8 (carro de 80 colunas); 13,6 no de 132 |
| `PosicionarComEspacos` | ESC/P | desligado |
| `DefinirAlturaDaPagina` | ESC/P | ligado |

`Salvar(Arquivo)` grava tudo na seção `[Impressao]` de um arquivo INI em UTF-8, mantendo as outras seções, e
`Carregar(Arquivo)` lê de volta. O que faltar no arquivo fica com o padrão; um valor inválido gera erro e nada é
alterado.

Para enviar por outro meio (porta serial, rede, outro sistema), use `Config.GerarBytes(Rel.Documento)` depois de
`Finalizar`, ou direto as classes `TGeradorESCPOS` e `TGeradorESCP`, que não dependem do Windows.
`EnviarParaImpressora(Nome, Bytes)` manda quaisquer bytes à fila, sem o driver interpretar (modo RAW). Isso vale para
os drivers comuns de impressora; drivers do tipo "v4" ou de impressoras virtuais podem não repassar os bytes.

### Impressora do Windows

- Em relatórios A4 e carta, o papel e a orientação são pedidos ao driver. Em `paFormulario`, vale o papel configurado
  no driver.
- `apReduzirSePreciso` imprime em tamanho real quando a grade cabe na área imprimível no lugar dela. Se não couber, a
  grade é movida o mínimo para dentro da área e, se ainda for maior, reduzida (com aviso). Nunca é ampliada.
- `apTamanhoReal` não move nem reduz, para formulários pré-impressos e etiquetas: o que cair fora da área é perdido.
- Um relatório mais alto que o papel do driver (um cupom longo, por exemplo) é reduzido inteiro. Em bobinas, prefira
  ESC/POS ou configure no driver um papel do tamanho necessário.
- A resolução vem do driver: se ele não for o do modelo, o tamanho sai errado.

### ESC/POS (impressora térmica)

Cada coluna da grade ocupa 12 pontos (fonte A) quando a grade cabe assim na bobina, ou 9 pontos (fonte B). Em 576
pontos: até 48 colunas na fonte A e até 64 na B. Grade maior gera erro. Em 58 mm, informe `LarguraEmPontos` (384 na
maioria das impressoras; 420 na Epson TM-T20).

| No relatório | No papel |
|---|---|
| Negrito, sublinhado, expandido | Iguais |
| Densidades (`es10cpp` a `es20cpp`) | Fonte A ou B, a que mais se aproximar |
| Itálico, cores, fundos | Não existem; ficam de fora |
| Imagens | Não são impressas; aviso |
| Linhas e caixas | Caracteres de caixa (na `pcWPC1252`, sinais simples). Entre linhas de texto fica um pequeno vão, menor com `lpp8` ou `EspacamentoDeLinha := 24` |
| Linhas vazias no fim da página | Não gastam papel |

As fontes da impressora podem ser mais largas que as do relatório. Um texto que bateria em outro vai para a direita
e, se não couber, para uma linha a mais, sempre com aviso: nada é descartado.

**Códigos.** Com `mcDaImpressora`, usam os comandos da própria impressora (`GS k` e `GS ( k`): saem rápido, mas o
desenho é o dela. Com `mcImagem`, vão como imagem, iguais aos do PDF, o que serve para impressoras sem esses comandos.
Um código ocupa as linhas da área dele sozinho: o que estiver ao lado é impresso abaixo, com aviso. Código de barras
grande demais para o comando da impressora vai como imagem; se nem assim couber na bobina, há erro.

A impressora precisa aceitar `GS P`, `ESC $` e a página de código escolhida. Impressoras compatíveis de outros
fabricantes podem numerar as páginas de outra forma ou não ter algum comando: confira com um teste.

### ESC/P (impressora matricial)

Os textos ficam nas mesmas colunas do PDF, em 10, 12, 15, 17 ou 20 por polegada, com negrito, itálico, sublinhado e
expandido. A grade precisa caber em `LarguraEmPolegadas`. Cores, fundos e imagens ficam de fora; dos códigos de
barras sai o texto legível, e o QR Code não sai.

- Em formulário, a altura informada à impressora é a quantidade de linhas da grade: até 127, ou um número inteiro de
  polegadas até 22. Em A4 e carta, é a altura da folha. `DefinirAlturaDaPagina := False` usa a do aparelho.
- As posições usam o comando `ESC $`. O manual da Epson indica que modelos antigos de 9 agulhas (como a LX-300
  original e a LX-810) não o têm: ligue `PosicionarComEspacos`.
- Pelo mesmo manual, a densidade de 15 por polegada não existe em todos os modelos de 9 agulhas.

## DANFE NFC-e

O documento auxiliar da Nota Fiscal de Consumidor Eletrônica, em bobina, a partir do XML da nota. A biblioteca **só
desenha**: não assina, não transmite, não consulta a SEFAZ e não guarda nada.

> Em conferência: ainda não foi comparado com um XML de homologação; em papel, só o exemplo fictício foi impresso.
> Veja [a situação](VALIDACAO.md#8-situação-do-danfe-nfc-e-etapa-6). As regras de cada estado não foram conferidas.

```pascal
uses
  Remalina.Relatorio, Remalina.NFCe, Remalina.DANFE.NFCe;

Rel := TRemalina.Create;
Danfe := TDanfeNFCe.Create;
try
  Nota := LerNFCeDeArquivo('nfce-autorizada.xml'); // ou LerNFCe(Texto) ou LerNFCe(Bytes)
  Danfe.Montar(Nota, Rel);                         // o relatório sai finalizado
  Rel.ExportarPDF('danfe.pdf');                    // ou PreVisualizar, ou Imprimir
finally
  Danfe.Free;
  Rel.Free;
end;
```

`Montar` descarta o que houver no relatório, define a grade (17 colunas e 8 linhas por polegada, com a altura do
conteúdo) e desenha o cupom. Confira `Rel.Avisos` depois.

| Propriedade de `TDanfeNFCe` | Efeito | Padrão |
|---|---|---|
| `Colunas` | Largura do cupom, de 32 a 64 | 48 (bobina de 80 mm) |
| `ImprimirItens` | Desligado, sai o DANFE resumido, onde a UF permitir. Na contingência os itens saem sempre | ligado |
| `ImprimirTributos` | Linha dos tributos totais (Lei 12.741/2012), quando o XML tem `vTotTrib` | ligado |
| `Via` | Na contingência, `viaConsumidor` ou `viaEstabelecimento`. Para as duas vias, monte e imprima duas vezes | `viaConsumidor` |

### Que XML é aceito

| Situação | XML | Resultado |
|---|---|---|
| Autorizada | `nfeProc`, com `cStat` 100 ou 150 | DANFE com o protocolo |
| Contingência offline (`tpEmis` 9) | `NFe` assinada, sem protocolo | DANFE com "EMITIDA EM CONTINGÊNCIA / Pendente de autorização" |
| Contingência já autorizada | `nfeProc` | DANFE com o aviso de contingência, sem "Pendente", e com o protocolo |
| Sem protocolo em emissão normal, rejeitada ou denegada | | Erro |
| Contingência EPEC, NF-e (modelo 55, veja [DANFE da NF-e](#danfe-da-nf-e)), outro leiaute | | Erro (não atendidos) |

A assinatura não é verificada. Um **cancelamento** é registrado em um evento à parte: o XML autorizado continua sendo
aceito, então é o seu programa que precisa saber se a nota foi cancelada. O XML precisa estar em UTF-8; documentos com
DOCTYPE são recusados.

### O que sai no cupom

Na ordem do manual: cabeçalho do emitente; aviso de contingência; itens (código, descrição, quantidade, unidade, valor
unitário e total); quantidade de itens, totais e pagamentos; endereço de consulta e chave de acesso; consumidor;
número, série, data e protocolo; mensagens do fisco e de homologação; QR Code centralizado; tributos e informações
complementares.

- Os textos e o QR Code são os do XML; nada é calculado além do valor total (produtos mais serviços).
- As datas saem no fuso escrito na data de emissão; se ela vier em UTC, no fuso do computador.
- "Valor a Pagar" aparece quando há desconto ou acréscimo, ou quando o valor da nota difere do total.
- O nome da forma de pagamento vem da tabela oficial; em "Outros", da descrição do XML.
- O QR Code tem nível M e é desenhado com pelo menos 25 mm de lado, sem a margem em branco (o manual pede 22 mm).
- Uma nota com mais de 1.500 linhas continua em outra página.

### Em cada saída

| Saída | Serve como DANFE |
|---|---|
| PDF, HTML, pré-visualização e impressora do Windows | Sim. A página tem a largura da grade; as margens laterais são as que a impressora deixa |
| ESC/POS | Sim. Em 58 mm, use `Colunas := 32` e `Config.LarguraEmPontos := 384` (420 na Epson TM-T20) |
| TXT e ESC/P | **Não**: não desenham o QR Code, que é obrigatório |

No DANFE NFC-e não há folha A4, logotipo no cabeçalho, QR Code na lateral nem desconto ou frete detalhados por item.

Os programas de exemplo geram e imprimem o DANFE de um arquivo. O primeiro comando não imprime nada:

```powershell
.\bin\Win32\Debug\ExemplosRemalina.exe danfe nota.xml pasta-de-saida
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe nota.xml escpos "Nome da impressora"
```

## DANFE da NF-e

O documento auxiliar da Nota Fiscal Eletrônica (modelo 55), em **A4 retrato**, no leiaute da NT 2026.010 (reforma
tributária). Como o da NFC-e, **só desenha**.

> Em conferência: ainda não foi comparado com um XML de homologação nem impresso em papel. Veja
> [a situação](VALIDACAO.md#9-situação-do-danfe-da-nf-e-etapa-7).

```pascal
uses
  Remalina.Relatorio, Remalina.NFe, Remalina.DANFE.NFe;

Rel := TRemalina.Create;
Danfe := TDanfeNFe.Create;
try
  Nota := LerNFeDeArquivo('nfe-autorizada.xml'); // ou LerNFe(Texto) ou LerNFe(Bytes)
  Danfe.Montar(Nota, Rel);                        // o relatório sai finalizado
  Rel.ExportarPDF('danfe.pdf');                   // ou PreVisualizar, ou Imprimir (modo Windows)
finally
  Danfe.Free;
  Rel.Free;
end;
```

`Montar` descarta o que houver no relatório, define a grade (155 colunas de 20 por polegada e 134 linhas de 12 por
polegada, em A4 com margem de 0,63 cm) e desenha quantas folhas forem precisas. Confira `Rel.Avisos` depois.

| Propriedade de `TDanfeNFe` | Efeito | Padrão |
|---|---|---|
| `ImprimirCanhoto` | O recibo de entrega no alto da primeira folha | ligado |
| `ProtocoloEPEC` | Número, data e hora do protocolo do evento EPEC, que não vem no XML. Obrigatório nessa contingência enquanto a nota não é autorizada | vazio |

### Que XML é aceito

| Emissão (`tpEmis`) | XML | Resultado |
|---|---|---|
| Normal (1) e SEFAZ virtual de contingência (6 e 7) | `nfeProc`, com `cStat` 100 ou 150 | DANFE com o protocolo |
| Formulário de segurança, FS (2) e FS-DA (5) | `NFe` assinada, com ou sem protocolo | Segundo código de barras, "Dados da NF-e", e o aviso de contingência; o protocolo, se houver, vai para as informações complementares |
| EPEC (4) | `NFe`, sem protocolo, com `ProtocoloEPEC` informado | Protocolo do EPEC e o aviso de contingência |
| Sem protocolo nas demais emissões, rejeitada, denegada, SCAN (3), NFC-e, outro leiaute | | Erro |

Imprimir no formulário de segurança certo é com quem usa a biblioteca. O código "Dados da NF-e" também está em
`DadosAdicionaisDaNFe`. A assinatura não é verificada, e um **cancelamento** posterior não aparece no XML.

### O que sai na folha

Canhoto; emitente, "DANFE", código de barras, chave de acesso e protocolo; natureza da operação, inscrições, CNPJ,
regime tributário; destinatário; fatura e duplicatas; totais dos produtos e da nota; ICMS e IPI; **IBS, CBS e
Imposto Seletivo**; ISSQN; transportador e volumes; itens; informações complementares, reservado ao fisco e QR Code.
As folhas seguintes repetem o cabeçalho e continuam os itens e as informações complementares.

- Os quadros de fatura e ISSQN só saem quando o XML tem os dados; as fileiras de FCP, DIFAL e ICMS monofásico, quando
  há valor diferente de zero; a de IBS e CBS monofásicos, quando o XML tem o grupo. O QR Code, quando há
  `infNFeSupl`.
- Cada item mostra, na coluna da descrição, o texto adicional, a unidade tributável quando difere da comercial, o
  desconto, o código, o NCM e a classificação tributária. Um item não é cortado: quebra em várias linhas.
- Com redução de alíquota (grupo `gRed`), sai a alíquota efetiva do IBS e da CBS.
- A data de autorização sai no fuso da data de emissão; a de saída, como está no XML.
- Cabem 80 duplicatas e 3 volumes nos quadros; os demais vão para as informações complementares, com aviso.
- Um campo com texto maior que o quadro é condensado e, se ainda passar, cortado, com aviso.

### Em cada saída

| Saída | Serve como DANFE |
|---|---|
| PDF, HTML, pré-visualização e impressora do Windows | Sim |
| TXT, ESC/P e ESC/POS | **Não** |

Não há modelo paisagem, DANFE Simplificado, logotipo nem quadro de local de retirada ou de entrega. O valor total
com IBS, CBS e IS (`vNFTot`) não é impresso; quando difere do valor da nota, há um aviso.

Os programas de exemplo geram e imprimem o DANFE de um arquivo. O primeiro comando não imprime nada:

```powershell
.\bin\Win32\Debug\ExemplosRemalina.exe danfe nfe.xml pasta-de-saida
```

```powershell
.\bin\Win32\Debug\ImpressaoRemalina.exe imprimir-danfe nfe.xml windows "Nome da impressora"
```

## Quando algo não cabe

| Situação | Comportamento |
|---|---|
| Linha ou coluna fora da grade | Erro (`ERemalina`) |
| Texto passa da borda | É cortado e registrado em `Rel.Avisos` |
| Número passa da borda | Erro: um valor nunca é cortado |
| Parágrafo passa do fim da página ou do máximo de linhas | É cortado e registrado em `Rel.Avisos` |
| Faixa maior que o espaço de uma página | Erro |
| Dados que a simbologia não aceita, ou grandes demais para um QR Code | Erro |
| Código com módulo pequeno demais para uma leitura segura | É desenhado e registrado em `Rel.Avisos` |
| Grade mais larga que a bobina (ESC/POS) ou que o carro (ESC/P) | Erro |
| Texto que não cabe nas fontes da térmica | Vai para a direita ou para outra linha, com aviso na impressão |
| Relatório maior que a área imprimível (modo Windows) | É reduzido, com aviso |

Textos com `{pagina}` ou `{paginas}` não são conferidos, porque o tamanho final só é conhecido na saída. Reserve espaço
para eles.

## Caracteres

O PDF usa a fonte Courier com a codificação WinAnsi (Windows-1252), que cobre o português. Caracteres fora dela não
aparecem corretamente. A pré-visualização e o HTML aplicam a mesma conversão, para mostrar o que vai para o PDF. O TXT
em UTF-8 mantém os caracteres originais. Em ESC/POS e ESC/P, o texto é convertido para a página de código escolhida;
o que ela não tiver vira `?`, e nenhum caractere do texto é enviado como comando.

## Organização das units

| Unit | Conteúdo | Depende de |
|---|---|---|
| `Remalina.Tipos`, `Remalina.Documento`, `Remalina.Relatorio` | Tipos, documento e API `TRemalina` | RTL |
| `Remalina.Imagem` | Leitura de PNG e JPEG | RTL |
| `Remalina.Texto` | Quebra por palavra | RTL |
| `Remalina.Codigos` | Códigos de barras e dígitos verificadores | RTL |
| `Remalina.QRCode` | Gerador de QR Code | RTL |
| `Remalina.Faixas` | Faixas, grupos e totais | RTL |
| `Remalina.Desenho` | Regras de desenho comuns às saídas gráficas | RTL |
| `Remalina.Saida.PDF`, `Remalina.Saida.HTML`, `Remalina.Saida.TXT` | Saídas em arquivo | RTL |
| `Remalina.Saida.Arquivo` | Gravação segura dos arquivos | RTL |
| `Remalina.Saida.Grade` | A página em caracteres: molduras, páginas de código e linhas impressas | RTL |
| `Remalina.Saida.ESCPOS`, `Remalina.Saida.ESCP` | Comandos de impressora térmica e matricial | RTL |
| `Remalina.Impressao` | Configuração de impressão e posição na folha | RTL |
| `Remalina.DFe` | Leitura do XML e formatação dos campos dos documentos fiscais | RTL (com o OmniXML) |
| `Remalina.NFCe` | Leitura do XML da NFC-e | RTL (com o OmniXML) |
| `Remalina.DANFE.NFCe` | Desenho do DANFE NFC-e | RTL |
| `Remalina.NFe` | Leitura do XML da NF-e | RTL (com o OmniXML) |
| `Remalina.DANFE.NFe` | Desenho do DANFE da NF-e | RTL |
| `Remalina.Preview.Calculos` | Zoom, navegação e rolagem | RTL |
| `Remalina.Saida.GDI` | Desenho de uma página em um `HDC` | API do Windows |
| `Remalina.Impressao.Windows` | Impressoras, envio à fila e impressão pelo driver | API do Windows |
| `Remalina.Preview` | Janela de pré-visualização | VCL |
