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
| Entrelinha | `lpp6`, `lpp8` (linhas por polegada) | `lpp6` |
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
5. `ExportarPDF`, `ExportarHTML`, `ExportarTXT` (ou os `Salvar...` correspondentes) e `PreVisualizar` (chamam
   `Finalizar` sozinhos)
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

Linhas e caixas passam pelo **centro** das células, então um texto na coluna seguinte não encosta nelas. O fundo cobre
as células inteiras.

### Estilos

`esNegrito`, `esItalico`, `esSublinhado`, `esExpandido` (dobra a largura) e `es10cpp` a `es20cpp`, que trocam a
densidade apenas daquele texto. A **posição** continua sendo medida nas colunas da página.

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

Negrito, cores, fundos e imagens não aparecem. Os textos mantêm o alinhamento nas colunas. Um texto condensado ocupa
mais colunas no TXT que no PDF: se encostar no seguinte, o seguinte vai para a direita e o caso é anotado em
`Exportador.Avisos`. Nenhum texto é cortado, então uma linha pode passar da largura da grade.

O TXT não é a saída para impressora matricial com comandos ESC/P, prevista no [roteiro](ROTEIRO.md).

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
igual ao de `ExportarPDF`. **Não há impressão**: ela está prevista no [roteiro](ROTEIRO.md).

### Tela e PDF

Com zoom abaixo de 100%, o negrito pode ficar pouco destacado, na tela e também em leitores de PDF.

As duas saídas leem o mesmo documento e seguem as mesmas regras de desenho (`Remalina.Desenho`). Pequenas diferenças
são esperadas:

- a tela usa a fonte Courier New do Windows, com as mesmas larguras da Courier do PDF;
- a tela alinha textos e linhas a pixels inteiros, então com pouco zoom o espaçamento entre letras pode parecer
  irregular;
- com zoom baixo, as duas linhas do traço duplo são afastadas o suficiente para continuarem separadas.

## Quando algo não cabe

| Situação | Comportamento |
|---|---|
| Linha ou coluna fora da grade | Erro (`ERemalina`) |
| Texto passa da borda | É cortado e registrado em `Rel.Avisos` |
| Número passa da borda | Erro: um valor nunca é cortado |
| Parágrafo passa do fim da página ou do máximo de linhas | É cortado e registrado em `Rel.Avisos` |
| Faixa maior que o espaço de uma página | Erro |

Textos com `{pagina}` ou `{paginas}` não são conferidos, porque o tamanho final só é conhecido na saída. Reserve espaço
para eles.

## Caracteres

O PDF usa a fonte Courier com a codificação WinAnsi (Windows-1252), que cobre o português. Caracteres fora dela não
aparecem corretamente. A pré-visualização e o HTML aplicam a mesma conversão, para mostrar o que vai para o PDF. O TXT
em UTF-8 mantém os caracteres originais.

## Organização das units

| Unit | Conteúdo | Depende de |
|---|---|---|
| `Remalina.Tipos`, `Remalina.Documento`, `Remalina.Relatorio` | Tipos, documento e API `TRemalina` | RTL |
| `Remalina.Imagem` | Leitura de PNG e JPEG | RTL |
| `Remalina.Texto` | Quebra por palavra | RTL |
| `Remalina.Faixas` | Faixas, grupos e totais | RTL |
| `Remalina.Desenho` | Regras de desenho comuns às saídas gráficas | RTL |
| `Remalina.Saida.PDF`, `Remalina.Saida.HTML`, `Remalina.Saida.TXT` | Saídas em arquivo | RTL |
| `Remalina.Saida.Arquivo` | Gravação segura dos arquivos | RTL |
| `Remalina.Preview.Calculos` | Zoom, navegação e rolagem | RTL |
| `Remalina.Saida.GDI` | Desenho de uma página em um `HDC` | API do Windows |
| `Remalina.Preview` | Janela de pré-visualização | VCL |
