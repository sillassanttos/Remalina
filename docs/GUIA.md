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
5. `ExportarPDF`, `SalvarPDF` ou `PreVisualizar` (chamam `Finalizar` sozinhos)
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

Linhas e caixas passam pelo **centro** das células, então um texto na coluna seguinte não encosta nelas. O fundo cobre
as células inteiras.

### Estilos

`esNegrito`, `esItalico`, `esSublinhado`, `esExpandido` (dobra a largura) e `es10cpp` a `es20cpp`, que trocam a
densidade apenas daquele texto. A **posição** continua sendo medida nas colunas da página.

### Cores

Formato `$RRGGBB`. Há constantes: `corPreto`, `corBranco`, `corCinza`, `corCinzaClaro`, `corVermelho`, `corVerde`,
`corAzul`.

## Cabeçalho e rodapé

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

A quebra de página é decisão do seu código: controle a linha atual e chame `NovaPagina`.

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

Textos com `{pagina}` ou `{paginas}` não são conferidos, porque o tamanho final só é conhecido na saída. Reserve espaço
para eles.

## Caracteres

O PDF usa a fonte Courier com a codificação WinAnsi (Windows-1252), que cobre o português. Caracteres fora dela não
aparecem corretamente. A pré-visualização aplica a mesma conversão, para mostrar o que vai para o PDF.

## Organização das units

| Unit | Conteúdo | Depende de |
|---|---|---|
| `Remalina.Tipos`, `Remalina.Documento`, `Remalina.Relatorio` | Tipos, documento e API `TRemalina` | RTL |
| `Remalina.Desenho` | Regras de desenho comuns às saídas | RTL |
| `Remalina.Saida.PDF` | Gerador de PDF | RTL |
| `Remalina.Preview.Calculos` | Zoom, navegação e rolagem | RTL |
| `Remalina.Saida.GDI` | Desenho de uma página em um `HDC` | API do Windows |
| `Remalina.Preview` | Janela de pré-visualização | VCL |
