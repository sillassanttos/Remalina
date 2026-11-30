# Remalina

Relatórios em estilo matricial para Delphi: você monta a página por **linha e coluna**, no código, vê na tela, gera
PDF, HTML ou TXT e imprime. Sem componentes para instalar na IDE, sem bibliotecas externas.

*English: Remalina is a small, dependency-free Delphi library to build dot-matrix style reports (row/column layout),
preview them on screen (VCL), export them to PDF, HTML or plain text and print them through the Windows driver,
ESC/POS or ESC/P. Code, API and documentation are in Brazilian Portuguese. Early development.*

> **Em desenvolvimento.** A API ainda pode mudar antes da versão 1.0.

![Listagem gerada pelo exemplo, com dados fictícios](docs/imagens/listagem.png)

## O que já funciona

- Grade de linhas e colunas com 10, 12, 15, 17 e 20 caracteres por polegada, 6, 8 ou 12 linhas por polegada
- Negrito, itálico, sublinhado, expandido, cores e altura da letra nas saídas gráficas
- Texto à esquerda, centralizado e à direita; valores no formato brasileiro
- Linhas e caixas simples ou duplas, fundos coloridos
- Imagens PNG (com transparência) e JPEG
- Códigos de barras EAN-13, EAN-8, Code 128, ITF e Code 39, e QR Code, com gerador próprio
- Texto com quebra por palavra
- Faixas com quebra de página automática, grupos em vários níveis, totais, cabeçalho, rodapé e sumário
- Cabeçalho e rodapé também por eventos de página, com "Página X de Y"
- Papel A4, carta ou do tamanho da grade (formulário contínuo, bobina, etiqueta)
- Exportação para PDF, HTML (um arquivo, pronto para imprimir) e TXT
- Pré-visualização na tela, com zoom, navegação entre páginas e botão para salvar em PDF (VCL)
- Impressão pelo driver do Windows, com escolha de impressora, cópias e páginas, e configuração gravável em arquivo
- Comandos ESC/POS (térmica) e ESC/P (matricial), gerados em memória ou enviados direto à fila da impressora
- DANFE NFC-e em bobina e DANFE da NF-e em A4 retrato, a partir do XML, **ainda em conferência** (veja abaixo)

**Documentos auxiliares em conferência:** montados a partir dos manuais e notas técnicas do Portal Nacional da NF-e
e testados só com XML fictício, sem conferência com XML de homologação. Em papel, só o exemplo da NFC-e, em uma
térmica de 80 mm; o DANFE da NF-e ainda não foi impresso. Veja a situação do
[DANFE NFC-e](docs/VALIDACAO.md#8-situação-do-danfe-nfc-e-etapa-6) e do
[DANFE da NF-e](docs/VALIDACAO.md#9-situação-do-danfe-da-nf-e-etapa-7).

**Conferência em papel parcial:** só em uma térmica de 80 mm (Epson TM-T20). A impressão matricial, a bobina de 58 mm
e impressoras de folha não foram testadas; veja
[a situação da impressão](docs/VALIDACAO.md#7-situação-da-impressão-etapa-5).

## O que está no [roteiro](docs/ROTEIRO.md)

A conferência dos documentos auxiliares e, mais adiante, ícones, logotipo e exemplos mestre-detalhe.

## Começando

Requer Delphi 10.2 Tokyo ou mais novo (testado no 10.2, Win32 e Win64).

```powershell
git clone https://github.com/sillassanttos/Remalina.git
cd Remalina
.\compilar.cmd
```

O script gera os exemplos em PDF, HTML e TXT e os comandos de impressora em `exemplos\saida\`, compila os exemplos com
janela e de impressão e roda os testes. Ele não imprime nada. Para ver a pré-visualização, abra o exemplo:

```powershell
.\bin\Win32\Debug\PreVisualizacaoRemalina.exe
```

**Testes:** o Delphi 10.2 não traz o [DUnitX](https://github.com/VSoftTechnologies/DUnitX) para Win32. Baixe os fontes,
copie `ambiente.exemplo.cmd` para `local\ambiente.cmd` e indique a pasta em `DUNITX`. Sem isso, o script gera os
exemplos, avisa que os testes não rodaram e termina com código 2. No mesmo arquivo dá para indicar outra pasta do
Delphi.

## Usando no seu projeto

Acrescente a pasta `src` ao *search path* do projeto. Não há pacote para instalar.

```pascal
uses
  Remalina.Tipos, Remalina.Relatorio;

procedure GerarRelatorio;
var
  Rel: TRemalina;
begin
  Rel := TRemalina.Create;
  try
    Rel.ConfigurarPagina(66, 80, cpp10, lpp6, paA4);
    Rel.Iniciar;
    Rel.TextoCentralizado(2, 1, 80, 'RELATÓRIO', [esNegrito, esExpandido]);
    Rel.Caixa(4, 1, 8, 80);
    Rel.Texto(6, 3, 'Total');
    Rel.Valor(6, 78, 1234.56);
    Rel.CodigoDeBarras(10, 1, 14, 30, sbEAN13, '200000012345');
    Rel.QRCode(16, 1, 27, 24, 'REMALINA PEDIDO 000123');
    Rel.ExportarPDF('relatorio.pdf');
    Rel.ExportarHTML('relatorio.html');
    Rel.ExportarTXT('relatorio.txt');
  finally
    Rel.Free;
  end;
end;
```

Para mostrar o relatório na tela em um programa VCL, acrescente `Remalina.Preview` ao `uses` e chame:

```pascal
PreVisualizar(Rel);
```

A janela não imprime. Quem só gera arquivos não precisa dessa unit, e o programa não passa a depender da VCL.

Para imprimir, escolha a forma e a impressora e chame `Imprimir`. Nada é impresso sem essa chamada:

```pascal
uses
  Remalina.Impressao, Remalina.Impressao.Windows;

// ... com o relatório montado:
Config := TConfiguracaoDeImpressao.Create;
try
  Config.Modo := imESCPOS;                    // ou imWindows, imESCP
  Config.Impressora := 'Nome da impressora';  // veja ListarImpressoras
  Imprimir(Rel, Config);
finally
  Config.Free;
end;
```

Para o DANFE NFC-e, leia o XML autorizado e monte o cupom. A biblioteca só desenha o documento auxiliar: não assina,
não transmite e não consulta a SEFAZ.

```pascal
uses
  Remalina.NFCe, Remalina.DANFE.NFCe;

// ... com um TRemalina criado:
Danfe := TDanfeNFCe.Create;
try
  Danfe.Montar(LerNFCeDeArquivo('nfce-autorizada.xml'), Rel);
  Rel.ExportarPDF('danfe.pdf'); // ou PreVisualizar(Rel), ou Imprimir(Rel, Config)
finally
  Danfe.Free;
end;
```

O DANFE da NF-e é montado do mesmo jeito, em A4 retrato, no leiaute da NT 2026.010:

```pascal
uses
  Remalina.NFe, Remalina.DANFE.NFe;

// ... com um TRemalina criado:
Danfe := TDanfeNFe.Create;
try
  Danfe.Montar(LerNFeDeArquivo('nfe-autorizada.xml'), Rel);
  Rel.ExportarPDF('danfe.pdf');
finally
  Danfe.Free;
end;
```

Veja o [guia de uso](docs/GUIA.md) e os relatórios completos em
[`exemplos/Exemplos.Relatorios.pas`](exemplos/Exemplos.Relatorios.pas), com faixas em
[`exemplos/Exemplos.Catalogo.pas`](exemplos/Exemplos.Catalogo.pas) e com códigos em
[`exemplos/Exemplos.Codigos.pas`](exemplos/Exemplos.Codigos.pas). O programa
[`exemplos/ImpressaoRemalina.dpr`](exemplos/ImpressaoRemalina.dpr) lista as impressoras, grava os comandos em arquivo
ou imprime um exemplo na impressora informada.

## Documentação

| Documento | Conteúdo |
|---|---|
| [Guia de uso](docs/GUIA.md) | Conceitos e API |
| [Roteiro](docs/ROTEIRO.md) | Etapas e situação |
| [Validação](docs/VALIDACAO.md) | Como conferir cada entrega |
| [Manutenção](docs/MANUTENCAO.md) | Versões, branches e publicação |
| [Como contribuir](CONTRIBUTING.md) | Regras para enviar mudanças |
| [Histórico](CHANGELOG.md) | O que mudou |

## Licença

[MIT](LICENSE).
