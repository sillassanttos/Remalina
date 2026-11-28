# Como validar

## 1. Automático

```powershell
.\compilar.cmd
```

```powershell
.\compilar.cmd Release
```

O script gera os exemplos e compila e roda os testes em Win32 e Win64. Qualquer falha encerra com erro. Para validar,
o código de saída precisa ser **0**; o código 2 significa que os testes não rodaram (veja o README sobre o DUnitX).

| Conjunto | O que garante |
|---|---|
| `testes/Testes.Relatorio.pas` | Regras da grade, cortes, eventos, alinhamento e medidas da página |
| `testes/Testes.PDF.pas` | Estrutura do arquivo, referências internas, acentos, compressão e saída determinística |

Toda correção de defeito começa por um teste que falha.

## 2. Visual

Abra os PDFs de `exemplos\saida\` em pelo menos um leitor de PDF e no navegador, e confira:

- [ ] `listagem.pdf`: três páginas, "Página X de Y", faixas alternadas, totais alinhados
- [ ] `pedido.pdf`: caixas fechadas, colunas alinhadas aos títulos, nada encostando nas linhas
- [ ] `cupom.pdf`: altura ajustada aos itens, texto centralizado
- [ ] `estilos.pdf`: cinco densidades, estilos, três alinhamentos e traços duplos
- [ ] Acentos corretos em todos

## 3. Por etapa futura

| Etapa | Conferência |
|---|---|
| Pré-visualização | Comparar a tela com o PDF do mesmo relatório |
| HTML | Abrir em dois navegadores e imprimir em PDF pelo navegador |
| Códigos de barras e QR | Ler com celular ou leitor físico, na tela e no papel |
| Térmica | Imprimir o cupom e conferir largura, corte e acentos |
| Matricial | Comparar os bytes com arquivos de referência; no papel, quando houver o aparelho |
| NFC-e e NF-e | Somente XML de homologação ou fictício; nunca nota real no repositório |

## 4. Antes de publicar uma versão

- [ ] `compilar.cmd` sem erros nem avisos novos, em Debug e Release
- [ ] Conferência visual feita
- [ ] `CHANGELOG.md` atualizado
- [ ] Nenhum dado real, caminho de máquina ou segredo nos arquivos
