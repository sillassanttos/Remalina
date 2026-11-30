# Histórico de mudanças

## Não publicado

### Acrescentado

- Modelo de documento por linha e coluna, sem dependência de VCL.
- API `TRemalina`: textos com estilos e alinhamento, valores no formato brasileiro, linhas, caixas, fundos e eventos de
  página com "Página X de Y".
- Gerador de PDF próprio, com compressão e saída determinística.
- Exemplos com dados fictícios: listagem agrupada, pedido, cupom e mostruário de estilos.
- Testes automatizados com DUnitX (Win32 e Win64) e script `compilar.cmd`.
- Pré-visualização na tela (`PreVisualizar`, unit `Remalina.Preview`, VCL): zoom (10% a 400%, tamanho real, largura e
  página inteira), navegação entre páginas, rolagem, atalhos de teclado e gravação em PDF. Não imprime.
- `Remalina.Desenho`, com as regras de desenho comuns ao PDF e à tela, e `Remalina.Saida.GDI`, que desenha uma página
  em um contexto de dispositivo do Windows.
- `TExportadorPDF.SalvarEmArquivo` e `TDocumento.ExigirPaginas`.
- Exemplo com janela (`exemplos/PreVisualizacaoRemalina.dpr`); `MontarExemplo` permite usar os relatórios fictícios sem
  gravar arquivo.
- Imagens PNG e JPEG (`Rel.Imagem`, unit `Remalina.Imagem`) no PDF, no HTML e na pré-visualização, com transparência e
  uma cópia só por imagem.
- Texto com quebra por palavra (`Rel.Paragrafo`, `Rel.QuebrarParagrafo`, unit `Remalina.Texto`).
- Faixas (`Remalina.Faixas`): quebra de página automática, grupos em vários níveis com cabeçalho repetido, totais por
  nível, cabeçalho e rodapé de página e sumário.
- Saída em HTML (`ExportarHTML`, `SalvarHTML`): um arquivo, com páginas em SVG nas posições do PDF.
- Saída em TXT (`ExportarTXT`, `SalvarTXT`), com molduras em caracteres e opções de codificação.
- Exemplo "Catálogo" com faixas, imagem e parágrafos. Todos os exemplos passam a ser gerados em PDF, HTML e TXT.

### Mudou

- Quem estendeu `TPintor` precisa implementar o novo método `Imagem`.
- A gravação em arquivo das saídas passou para `Remalina.Saida.Arquivo`.
