/// Comandos ESC/POS: bytes de referência, páginas de código, ajustes de linha, códigos de
/// barras, QR Code e corte. Nada é enviado a impressoras.
unit Testes.ESCPOS;

interface

uses
  System.SysUtils, System.Classes,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Documento, Remalina.Relatorio, Remalina.Codigos,
  Remalina.Saida.Grade, Remalina.Saida.ESCPOS,
  Testes.Bytes;

type
  [TestFixture]
  TTestesCaracteresDeImpressora = class
  public
    [Test] procedure AcentosNasPaginasDeCodigo;
    [Test] procedure MoldurasTemOsCodigosDaPC850;
    [Test] procedure TextoNuncaViraComando;
    [Test] procedure CadaCaractereOcupaUmByte;
    [Test] procedure SoAWindows1252NaoTemMolduras;
  end;

  [TestFixture]
  TTestesLinhasImpressas = class
  private
    FRel: TRemalina;
    /// Os trechos de uma linha como "[posição texto]", com colunas de 1 unidade.
    function Linha(ANumero: Integer; AMoldura: TMolduraImpressa = miSimples): string;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure TextosMantemOAlinhamento;
    [Test] procedure MoldurasOcupamAsColunasLivres;
    [Test] procedure EspacoSobreALinhaDivideOTexto;
    [Test] procedure SemMolduraSoSaemOsTextos;
    [Test] procedure EspacosSoSaemQuandoSublinhados;
  end;

  [TestFixture]
  TTestesESCPOS = class
  private
    FRel: TRemalina;
    FGerador: TGeradorESCPOS;
    procedure Montar(ALinhas, AColunas: Integer; ADensidade: TDensidade = cpp17);
    function Gerar: TBytes;
    function Tem(const AHexa: string): Boolean;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure TextosEMoldurasConferemComAReferencia;
    [Test] procedure CodigosDaImpressoraConferemComAReferencia;
    [Test] procedure LinhasVaziasDoFimNaoGastamPapel;
    [Test] procedure TextoQueBateEmOutroVaiParaADireita;
    [Test] procedure TextoQueNaoCabeVaiParaALinhaDeBaixo;
    [Test] procedure TextoMaiorQueABobinaEDividido;
    [Test] procedure ContinuacaoNaoSobeAcimaDoComeco;
    [Test] procedure GradeLargaUsaAFonteB;
    [Test] procedure GradeMaiorQueABobinaGeraErro;
    [Test] procedure Bobina58;
    [Test] procedure OpcoesDeCorte;
    [Test] procedure CorteACadaPaginaEAvancoFinal;
    [Test] procedure SoAsPaginasPedidas;
    [Test] procedure PaginaInexistenteGeraErro;
    [Test] procedure ConfiguracaoInvalidaGeraErro;
    [Test] procedure PaginaDeCodigoEEspacamento;
    [Test] procedure Code128LevaAsTrocasDeConjunto;
    [Test] procedure Code128VoltaAosDadosOriginais;
    [Test] procedure SimbologiasUsamOsNumerosDoComando;
    [Test] procedure CodigoComoImagemTemAsMesmasBarras;
    [Test] procedure QRComoImagemTemOsMesmosModulos;
    [Test] procedure CodigoGrandeDemaisViraImagem;
    [Test] procedure CodigoQueNaoCabeGeraErro;
    [Test] procedure CodigosLadoALadoSaoAvisados;
    [Test] procedure GravaOsMesmosBytesEmArquivo;
  end;

implementation

uses
  System.IOUtils;

{ TTestesCaracteresDeImpressora }

procedure TTestesCaracteresDeImpressora.AcentosNasPaginasDeCodigo;
const
  Acentos = 'áàâãéêíóôõúüçÁÀÂÃÉÊÍÓÔÕÚÜÇ';
begin
  // Valores das tabelas publicadas de cada página de código.
  Assert.AreEqual('A0 85 83 C6 82 88 A1 A2 93 E4 A3 81 87 B5 B7 B6 C7 90 D2 D6 E0 E2 E5 E9 ' +
    '9A 80', EmHexa(CodificarParaImpressora(Acentos, pcPC850)));
  Assert.AreEqual('A0 85 83 84 82 88 A1 A2 93 94 A3 81 87 86 91 8F 8E 90 89 8B 9F 8C 99 96 ' +
    '9A 80', EmHexa(CodificarParaImpressora(Acentos, pcPC860)));
  Assert.AreEqual('E1 E0 E2 E3 E9 EA ED F3 F4 F5 FA FC E7 C1 C0 C2 C3 C9 CA CD D3 D4 D5 DA ' +
    'DC C7', EmHexa(CodificarParaImpressora(Acentos, pcWPC1252)));
  // A PC858 é a PC850 com o euro no lugar do i sem ponto.
  Assert.AreEqual('C6 D5', EmHexa(CodificarParaImpressora('ã€', pcPC858)));
end;

procedure TTestesCaracteresDeImpressora.MoldurasTemOsCodigosDaPC850;
begin
  Assert.AreEqual('C4 B3 DA BF C0 D9 C3 B4 C2 C1 C5',
    EmHexa(CodificarParaImpressora('─│┌┐└┘├┤┬┴┼', pcPC850)));
  Assert.AreEqual('CD BA C9 BB C8 BC CC B9 CB CA CE',
    EmHexa(CodificarParaImpressora('═║╔╗╚╝╠╣╦╩╬', pcPC850)));
  Assert.AreEqual('C4 B3 CD BA', EmHexa(CodificarParaImpressora('─│═║', pcPC860)));
end;

procedure TTestesCaracteresDeImpressora.TextoNuncaViraComando;
var
  Valor: Byte;
  Texto: string;
begin
  // ESC, GS, avanços e as setas que o Windows converte para códigos de controle.
  Texto := 'a' + #27 + #29 + #10 + #13 + #12 + #0 + #127 + '←→↑↓♪♀○◘b';
  for Valor in CodificarParaImpressora(Texto, pcPC850) do
    Assert.IsTrue((Valor >= 32) and (Valor <> 127), 'byte de controle ' + IntToStr(Valor));
end;

procedure TTestesCaracteresDeImpressora.CadaCaractereOcupaUmByte;
begin
  // U+1F600 são dois Char: vira um "?" só. Um sinal fora da página também.
  Assert.AreEqual('61 3F 62 3F', EmHexa(CodificarParaImpressora('a'#$D83D#$DE00'b'#$4E2D,
    pcPC850)));
  Assert.AreEqual<Integer>(0, Length(CodificarParaImpressora('', pcPC850)));
end;

procedure TTestesCaracteresDeImpressora.SoAWindows1252NaoTemMolduras;
begin
  Assert.IsTrue(TemCaracteresGraficos(pcPC850));
  Assert.IsTrue(TemCaracteresGraficos(pcPC860));
  Assert.IsTrue(TemCaracteresGraficos(pcPC858));
  Assert.IsFalse(TemCaracteresGraficos(pcWPC1252));
end;

{ TTestesLinhasImpressas }

procedure TTestesLinhasImpressas.Preparar;
begin
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(3, 20);
  FRel.Iniciar;
end;

procedure TTestesLinhasImpressas.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesLinhasImpressas.Linha(ANumero: Integer; AMoldura: TMolduraImpressa): string;
var
  Linhas: TArray<TLinhaImpressa>;
  Trecho: TTrechoImpresso;
begin
  Linhas := MontarLinhasImpressas(FRel.Documento, 0, 1,
    function(AEstilos: TEstilos): Double
    begin
      Result := 1;
    end, AMoldura, False, False);
  Assert.AreEqual<Integer>(3, Length(Linhas));
  Result := '';
  for Trecho in Linhas[ANumero - 1] do
    Result := Result + Format('[%g %s]', [Trecho.X, Trecho.Texto]);
end;

procedure TTestesLinhasImpressas.TextosMantemOAlinhamento;
begin
  FRel.TextoDireita(1, 20, 'fim');
  FRel.Texto(1, 1, 'ini');
  FRel.TextoCentralizado(1, 7, 14, 'meio');
  Assert.AreEqual('[0 ini][8 meio][17 fim]', Linha(1));
end;

procedure TTestesLinhasImpressas.MoldurasOcupamAsColunasLivres;
begin
  FRel.LinhaHorizontal(1, 1, 20);
  FRel.Texto(1, 5, 'TÍTULO');
  Assert.AreEqual('[0 ----][4 TÍTULO][10 ----------]', Linha(1));
end;

procedure TTestesLinhasImpressas.EspacoSobreALinhaDivideOTexto;
begin
  FRel.LinhaVertical(6, 1, 3);
  FRel.Texto(2, 2, 'abcd efg  h');
  // A coluna 6 cai no espaço depois de "abcd"; os outros espaços não atrapalham.
  Assert.AreEqual('[1 abcd][5 |][6 efg  h]', Linha(2));
end;

procedure TTestesLinhasImpressas.SemMolduraSoSaemOsTextos;
begin
  FRel.Caixa(1, 1, 3, 20);
  FRel.Texto(2, 3, 'x');
  Assert.AreEqual('[2 x]', Linha(2, miNenhuma));
  Assert.AreEqual('', Linha(1, miNenhuma));
end;

procedure TTestesLinhasImpressas.EspacosSoSaemQuandoSublinhados;
begin
  FRel.Texto(1, 3, '   ');
  FRel.Texto(2, 3, '   ', [esSublinhado]);
  Assert.AreEqual('', Linha(1));
  Assert.AreEqual('[2    ]', Linha(2));
end;

{ TTestesESCPOS }

procedure TTestesESCPOS.Preparar;
begin
  FRel := TRemalina.Create;
  FGerador := TGeradorESCPOS.Create;
end;

procedure TTestesESCPOS.Limpar;
begin
  FreeAndNil(FGerador);
  FreeAndNil(FRel);
end;

procedure TTestesESCPOS.Montar(ALinhas, AColunas: Integer; ADensidade: TDensidade);
begin
  FRel.ConfigurarPagina(ALinhas, AColunas, ADensidade, lpp8);
  FRel.Iniciar;
end;

function TTestesESCPOS.Gerar: TBytes;
begin
  FRel.Finalizar;
  Result := FGerador.Gerar(FRel.Documento);
end;

function TTestesESCPOS.Tem(const AHexa: string): Boolean;
begin
  Result := Procurar(Gerar, LerHexa(AHexa)) >= 0;
end;

procedure TTestesESCPOS.TextosEMoldurasConferemComAReferencia;
begin
  Montar(6, 48);
  FRel.TextoCentralizado(1, 1, 48, 'AÇÃO', [esNegrito]);
  FRel.Texto(2, 1, 'ok');
  FRel.TextoDireita(2, 48, '9,90');
  FRel.LinhaHorizontal(3, 1, 48, trDuplo);
  FRel.Texto(5, 3, 'x', [esSublinhado, esExpandido]);
  FRel.Texto(6, 1, 'ã', [es20cpp]);
  ConferirReferencia('escpos-textos.hex', Gerar);
  Assert.AreEqual<Integer>(0, FGerador.Avisos.Count, FGerador.Avisos.Text);
end;

procedure TTestesESCPOS.CodigosDaImpressoraConferemComAReferencia;
begin
  Montar(12, 48);
  FRel.CodigoDeBarras(1, 1, 3, 48, sbEAN13, '200000012345');
  FRel.QRCode(5, 1, 12, 16, 'AB');
  ConferirReferencia('escpos-codigos.hex', Gerar);
  Assert.AreEqual<Integer>(0, FGerador.Avisos.Count, FGerador.Avisos.Text);
end;

procedure TTestesESCPOS.LinhasVaziasDoFimNaoGastamPapel;
begin
  Montar(40, 48);
  FRel.Texto(2, 1, 'a');
  // Uma linha em branco antes, nenhuma depois.
  Assert.IsTrue(Tem('1B 33 19 0A 61 0A 1D 56'));
end;

procedure TTestesESCPOS.TextoQueBateEmOutroVaiParaADireita;
begin
  Montar(1, 48);
  FRel.Texto(1, 1, 'ABCDEF');
  FRel.Texto(1, 4, 'Z');
  // Uma coluna depois do primeiro: 6 x 12 + 12 = 84.
  Assert.IsTrue(Tem('41 42 43 44 45 46 1B 24 54 00 5A 0A'));
  Assert.AreEqual<Integer>(1, FGerador.Avisos.Count);
  Assert.Contains(FGerador.Avisos[0], 'deslocado');
end;

procedure TTestesESCPOS.TextoQueNaoCabeVaiParaALinhaDeBaixo;
begin
  Montar(1, 48);
  FRel.Texto(1, 1, StringOfChar('a', 40));
  FRel.TextoDireita(1, 48, 'VALOR 123456');
  // O segundo sai inteiro, na linha seguinte, ainda alinhado à direita (ponto 432).
  Assert.IsTrue(Tem('61 0A 1B 24 B0 01 56 41 4C 4F 52 20 31 32 33 34 35 36 0A'));
  Assert.Contains(FGerador.Avisos.Text, 'linha de baixo');
end;

procedure TTestesESCPOS.TextoMaiorQueABobinaEDividido;
var
  Bytes: TBytes;
  Valor: Byte;
  Quantidade: Integer;
begin
  // Em ESC/POS o expandido dobra a fonte B, mais larga que a letra da grade de 20 por
  // polegada: 64 colunas de 9 pontos.
  FRel.ConfigurarPagina(1, 64, cpp12, lpp8);
  FRel.Iniciar;
  FRel.Texto(1, 1, StringOfChar('q', 60), [es20cpp, esExpandido]);
  Bytes := Gerar;
  Quantidade := 0;
  for Valor in Bytes do
    if Valor = Ord('q') then
      Inc(Quantidade);
  Assert.AreEqual<Integer>(Length(TComandoTexto(FRel.Documento.Paginas[0].Comandos[0]).Texto),
    Quantidade, 'nenhum caractere pode sumir');
  Assert.Contains(FGerador.Avisos.Text, 'dividido');
end;

procedure TTestesESCPOS.ContinuacaoNaoSobeAcimaDoComeco;
var
  Bytes: TBytes;
  Comeco: Integer;
begin
  FRel.ConfigurarPagina(1, 64, cpp12, lpp8);
  FRel.Iniciar;
  FRel.Texto(1, 1, 'curto');
  // Dividido em dois pedaços; o último caberia ao lado do texto curto, mas fica embaixo.
  FRel.Texto(1, 8, StringOfChar('q', 32) + 'zz', [es20cpp, esExpandido]);
  Bytes := Gerar;
  Comeco := Procurar(Bytes, TEncoding.ASCII.GetBytes('qqqq'));
  Assert.IsTrue(Comeco >= 0);
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('zz')) > Comeco);
end;

procedure TTestesESCPOS.GradeLargaUsaAFonteB;
begin
  Montar(1, 64);
  FRel.TextoDireita(1, 64, 'fim');
  // Fonte B, colunas de 9 pontos: 64 x 9 - 27 = 549.
  Assert.IsTrue(Tem('1B 4D 01 1B 24 25 02 66 69 6D 0A'));
end;

procedure TTestesESCPOS.GradeMaiorQueABobinaGeraErro;
begin
  Montar(1, 65);
  Assert.WillRaise(
    procedure
    begin
      Gerar;
    end, ERemalina);
end;

procedure TTestesESCPOS.Bobina58;
begin
  FGerador.LarguraEmPontos := PontosBobina58mm;
  Montar(1, 32);
  FRel.TextoDireita(1, 32, 'ok');
  // 32 x 12 - 24 = 360.
  Assert.IsTrue(Tem('1B 24 68 01 6F 6B 0A'));
end;

procedure TTestesESCPOS.OpcoesDeCorte;
begin
  Montar(1, 48);
  FRel.Texto(1, 1, 'a');
  Assert.IsTrue(Tem('61 0A 1D 56 42 00 1B 40'));
  FGerador.Corte := crTotal;
  Assert.IsTrue(Tem('61 0A 1D 56 41 00 1B 40'));
  FGerador.Corte := crNenhum;
  Assert.IsTrue(Tem('61 0A 1B 40'));
  Assert.IsFalse(Tem('1D 56'));
end;

procedure TTestesESCPOS.CorteACadaPaginaEAvancoFinal;
var
  Corte: TBytes;
begin
  Montar(1, 48);
  FRel.Texto(1, 1, 'a');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'b');
  Corte := LerHexa('1D 56 42 00');
  Assert.AreEqual<Integer>(1, Vezes(Gerar, Corte));
  Assert.IsTrue(Tem('61 0A 62 0A 1D 56'));
  FGerador.CortarCadaPagina := True;
  FGerador.AvancoFinal := 3;
  Assert.AreEqual<Integer>(2, Vezes(Gerar, Corte));
  Assert.IsTrue(Tem('61 0A 1B 64 03 1D 56 42 00 62 0A 1B 64 03 1D 56 42 00'));
end;

procedure TTestesESCPOS.SoAsPaginasPedidas;
var
  Bytes: TBytes;
begin
  Montar(1, 48);
  FRel.Texto(1, 1, 'Pagina {pagina} de {paginas}');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'segunda');
  FRel.NovaPagina;
  FRel.Texto(1, 1, 'Pagina {pagina} de {paginas}');
  FRel.Finalizar;
  Bytes := FGerador.Gerar(FRel.Documento, TArray<Integer>.Create(2));
  // A numeração continua a do relatório inteiro.
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('Pagina 3 de 3')) >= 0);
  Assert.IsTrue(Procurar(Bytes, TEncoding.ASCII.GetBytes('segunda')) < 0);
end;

procedure TTestesESCPOS.PaginaInexistenteGeraErro;
begin
  Montar(1, 48);
  FRel.Finalizar;
  Assert.WillRaise(
    procedure
    begin
      FGerador.Gerar(FRel.Documento, TArray<Integer>.Create(1));
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      FGerador.Gerar(FRel.Documento, nil);
    end, ERemalina);
end;

procedure TTestesESCPOS.ConfiguracaoInvalidaGeraErro;

  procedure Falha(const AMotivo: string);
  begin
    Assert.WillRaise(
      procedure
      begin
        FGerador.Gerar(FRel.Documento);
      end, ERemalina, AMotivo);
  end;

begin
  Montar(1, 20);
  FRel.Finalizar;
  FGerador.PontosPorPolegada := 300;
  Falha('resolução');
  FGerador.PontosPorPolegada := 203;
  FGerador.LarguraEmPontos := 0;
  Falha('largura');
  FGerador.LarguraEmPontos := PontosBobina80mm;
  FGerador.EspacamentoDeLinha := 256;
  Falha('espaçamento');
  FGerador.EspacamentoDeLinha := 0;
  FGerador.AvancoFinal := -1;
  Falha('avanço');
end;

procedure TTestesESCPOS.PaginaDeCodigoEEspacamento;
begin
  FRel.ConfigurarPagina(1, 40, cpp10, lpp6);
  FRel.Iniciar;
  FRel.Texto(1, 1, 'ã');
  FRel.LinhaHorizontal(1, 3, 4);
  // 6 linhas por polegada a 203 pontos: 34.
  Assert.IsTrue(Tem('1B 74 02 1B 33 22'));
  FGerador.PaginaDeCodigo := pcPC860;
  Assert.IsTrue(Tem('1B 74 03'));
  Assert.IsTrue(Tem('84 1B 24 18 00 C4 C4 0A'));
  FGerador.PaginaDeCodigo := pcPC858;
  Assert.IsTrue(Tem('1B 74 13'));
  FGerador.PaginaDeCodigo := pcWPC1252;
  Assert.IsTrue(Tem('1B 74 10'));
  // Sem caracteres de caixa nesta página: sinais simples.
  Assert.IsTrue(Tem('E3 1B 24 18 00 2D 2D 0A'));
  FGerador.EspacamentoDeLinha := 24;
  Assert.IsTrue(Tem('1B 33 18'));
  FGerador.PontosPorPolegada := 180;
  FGerador.EspacamentoDeLinha := 0;
  Assert.IsTrue(Tem('1D 50 B4 B4'));
  Assert.IsTrue(Tem('1B 33 1E'));
end;

procedure TTestesESCPOS.Code128LevaAsTrocasDeConjunto;

  procedure Conferir(const ADados, AHexa: string);
  begin
    Assert.AreEqual(AHexa, EmHexa(DadosCode128ESCPOS(ADados)), ADados);
  end;

begin
  // Conjunto C: cada par de dígitos é um byte de 0 a 99.
  Conferir('123456', '7B 43 0C 22 38');
  // A chave literal é dobrada.
  Conferir('AB{c', '7B 42 41 42 7B 7B 63');
  // Troca de B para C no meio.
  Conferir('Ab12345678', '7B 42 41 62 7B 43 0C 22 38 4E');
  // Troca temporária para um caractere de controle.
  Conferir('a'#9'a', '7B 42 61 7B 53 09 61');
  // Começo no conjunto A.
  Conferir(#1'AB', '7B 41 01 41 42');
end;

procedure TTestesESCPOS.Code128VoltaAosDadosOriginais;
const
  Amostras = 'aZ09 {}~'#0#9#31#127'0123456789';
var
  Caso, I: Integer;
  Dados, Lido: string;
  Bytes: TBytes;
  Conjunto, Efetivo: Byte;
  Trocado: Boolean;
begin
  RandSeed := 1234;
  for Caso := 1 to 2000 do
  begin
    Dados := '';
    for I := 1 to 1 + Random(24) do
      Dados := Dados + Amostras.Chars[Random(Amostras.Length)];
    // Lê os bytes como a impressora leria.
    Bytes := DadosCode128ESCPOS(Dados);
    Assert.AreEqual<Integer>(Ord('{'), Bytes[0]);
    Conjunto := Bytes[1];
    Trocado := False;
    Lido := '';
    I := 2;
    while I < Length(Bytes) do
    begin
      // "{" seguido de outra "{" é a própria chave. No conjunto C os bytes vão só até 99,
      // então ali "{" sempre é um comando.
      if (Bytes[I] = Ord('{')) and ((Conjunto = Ord('C')) or (Bytes[I + 1] <> Ord('{'))) then
      begin
        if Bytes[I + 1] = Ord('S') then
          Trocado := True
        else
          Conjunto := Bytes[I + 1];
        Inc(I, 2);
        Continue;
      end;
      Efetivo := Conjunto;
      if Trocado then
        if Conjunto = Ord('A') then
          Efetivo := Ord('B')
        else
          Efetivo := Ord('A');
      Trocado := False;
      if Efetivo = Ord('C') then
        Lido := Lido + Format('%.2d', [Bytes[I]])
      else
      begin
        if Bytes[I] = Ord('{') then
          Inc(I);
        Lido := Lido + Char(Bytes[I]);
      end;
      Inc(I);
    end;
    Assert.AreEqual(Dados, Lido, 'caso ' + IntToStr(Caso) + ': ' + EmHexa(Bytes));
  end;
end;

procedure TTestesESCPOS.SimbologiasUsamOsNumerosDoComando;
begin
  Montar(20, 48);
  FRel.CodigoDeBarras(1, 1, 3, 48, sbEAN8, '2001234');
  FRel.CodigoDeBarras(5, 1, 7, 48, sbITF, '1234567890');
  FRel.CodigoDeBarras(9, 1, 11, 48, sbCode39, 'AB-1');
  FRel.CodigoDeBarras(13, 1, 15, 48, sbCode128, '123456', False);
  // EAN-8 com o verificador calculado.
  Assert.IsTrue(Tem('1D 6B 44 08 32 30 30 31 32 33 34 32'));
  Assert.IsTrue(Tem('1D 6B 46 0A 31 32 33 34 35 36 37 38 39 30'));
  Assert.IsTrue(Tem('1D 6B 45 04 41 42 2D 31'));
  // Sem texto legível.
  Assert.IsTrue(Tem('1D 48 00 1D 66 00 1D 6B 49 05 7B 43 0C 22 38'));
end;

procedure TTestesESCPOS.CodigoComoImagemTemAsMesmasBarras;
var
  Bytes: TBytes;
  Codigo: TCodigoDeBarras;
  Inicio, Largura, Altura, I, Ponto, X: Integer;
  Escuro: Boolean;
begin
  Montar(3, 48);
  FRel.CodigoDeBarras(1, 1, 3, 48, sbEAN13, '200000012345');
  FGerador.Codigos := mcImagem;
  Bytes := Gerar;
  Assert.IsTrue(Procurar(Bytes, LerHexa('1D 6B')) < 0);
  Inicio := Procurar(Bytes, LerHexa('1D 76 30 00'));
  Assert.IsTrue(Inicio >= 0);
  Largura := Bytes[Inicio + 4] + 256 * Bytes[Inicio + 5];
  Altura := Bytes[Inicio + 6] + 256 * Bytes[Inicio + 7];
  // 95 módulos de 5 pontos a partir do ponto 50; barras com 2 linhas de 25 pontos.
  Assert.AreEqual<Integer>((50 + 475 + 7) div 8, Largura);
  Assert.AreEqual<Integer>(50, Altura);
  Codigo := CodificarBarras(sbEAN13, '200000012345');
  for I := 0 to Altura - 1 do
    for Ponto := 0 to Largura * 8 - 1 do
    begin
      Escuro := Bytes[Inicio + 8 + I * Largura + Ponto div 8] and ($80 shr (Ponto mod 8)) <> 0;
      X := Ponto - 50;
      Assert.AreEqual((X >= 0) and (X < 475) and Codigo.Modulos[X div 5], Escuro,
        Format('linha %d, ponto %d', [I, Ponto]));
    end;
  // O texto legível vai logo abaixo, centralizado: 50 + (475 - 156) / 2 = 209.
  Assert.IsTrue(Procurar(Bytes, LerHexa('1B 24 D1 00 32 30 30 30 30 30 30 31 32 33 34 35 35 0A'),
    Inicio) >= 0);
end;

procedure TTestesESCPOS.QRComoImagemTemOsMesmosModulos;
var
  Bytes: TBytes;
  Comando: TComandoQR;
  Inicio, Largura, Altura, Linha, Ponto, X: Integer;
  Escuro, Esperado: Boolean;
begin
  Montar(8, 16);
  FRel.QRCode(1, 1, 8, 16, 'AB');
  FGerador.Codigos := mcImagem;
  Bytes := Gerar;
  Assert.IsTrue(Procurar(Bytes, LerHexa('1D 28 6B')) < 0);
  Inicio := Procurar(Bytes, LerHexa('1B 4A 25 1D 76 30 00'));
  Assert.IsTrue(Inicio >= 0);
  Inc(Inicio, 3);
  Largura := Bytes[Inicio + 4] + 256 * Bytes[Inicio + 5];
  Altura := Bytes[Inicio + 6] + 256 * Bytes[Inicio + 7];
  Assert.AreEqual<Integer>((33 + 126 + 7) div 8, Largura);
  Assert.AreEqual<Integer>(126, Altura);
  Comando := TComandoQR(FRel.Documento.Paginas[0].Comandos[0]);
  for Linha := 0 to Altura - 1 do
    for Ponto := 0 to Largura * 8 - 1 do
    begin
      Escuro := Bytes[Inicio + 8 + Linha * Largura + Ponto div 8] and ($80 shr (Ponto mod 8)) <> 0;
      X := Ponto - 33;
      Esperado := (X >= 0) and (X < 126) and Comando.Matriz.Escuro(X div 6, Linha div 6);
      Assert.AreEqual(Esperado, Escuro, Format('linha %d, ponto %d', [Linha, Ponto]));
    end;
end;

procedure TTestesESCPOS.CodigoGrandeDemaisViraImagem;
begin
  Montar(3, 48);
  // Mais de 288 módulos: com 2 pontos por módulo passa dos 576 pontos.
  FRel.CodigoDeBarras(1, 1, 3, 48, sbCode128, 'ABCDEFGHIJKLMNOPQRSTUVWXYZ');
  Assert.IsTrue(Tem('1D 76 30 00'));
  Assert.IsFalse(Tem('1D 6B'));
  Assert.Contains(FGerador.Avisos.Text, 'imagem');
  Assert.Contains(FGerador.Avisos.Text, 'finas');
end;

procedure TTestesESCPOS.CodigoQueNaoCabeGeraErro;
begin
  Montar(3, 48);
  FRel.CodigoDeBarras(1, 1, 3, 48, sbCode128, StringOfChar('A', 60));
  Assert.WillRaise(
    procedure
    begin
      Gerar;
    end, ERemalina);
end;

procedure TTestesESCPOS.CodigosLadoALadoSaoAvisados;
begin
  Montar(8, 48);
  FRel.CodigoDeBarras(1, 1, 3, 20, sbEAN8, '2001234');
  FRel.CodigoDeBarras(1, 26, 3, 48, sbEAN8, '2001234');
  FRel.Texto(2, 22, 'lado');
  Gerar;
  Assert.Contains(FGerador.Avisos.Text, 'um abaixo do outro');
  Assert.Contains(FGerador.Avisos.Text, 'impresso abaixo');
  // Os dois códigos e o texto saem.
  Assert.AreEqual<Integer>(2, Vezes(Gerar, LerHexa('1D 6B 44')));
  Assert.IsTrue(Tem('6C 61 64 6F'));
end;

procedure TTestesESCPOS.GravaOsMesmosBytesEmArquivo;
var
  Pasta, Arquivo: string;
begin
  Montar(1, 20);
  FRel.Texto(1, 1, 'a');
  FRel.Finalizar;
  Pasta := TPath.Combine(TPath.GetTempPath, 'remalina-' + TPath.GetGUIDFileName);
  Arquivo := TPath.Combine(Pasta, 'saida.bin');
  try
    FGerador.SalvarEmArquivo(FRel.Documento, Arquivo);
    Assert.AreEqual(EmHexa(Gerar), EmHexa(TFile.ReadAllBytes(Arquivo)));
  finally
    if TDirectory.Exists(Pasta) then
      TDirectory.Delete(Pasta, True);
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesCaracteresDeImpressora);
  TDUnitX.RegisterTestFixture(TTestesLinhasImpressas);
  TDUnitX.RegisterTestFixture(TTestesESCPOS);

end.
