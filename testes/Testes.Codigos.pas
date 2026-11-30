/// Códigos de barras (dígitos verificadores e barras) e o desenho deles e do QR Code em
/// todas as saídas.
unit Testes.Codigos;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Math,
  Vcl.Graphics,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.Codigos, Remalina.QRCode, Remalina.Documento, Remalina.Desenho,
  Remalina.Imagem, Remalina.Relatorio, Remalina.Saida.PDF, Remalina.Saida.HTML,
  Remalina.Saida.TXT, Remalina.Saida.GDI;

type
  [TestFixture]
  TTestesBarras = class
  private
    function Barras(ASimbologia: TSimbologia; const ADados: string): string;
    procedure Recusa(ASimbologia: TSimbologia; const ADados: string);
  public
    [Test] procedure DigitoGS1ConfereComValoresDeReferencia;
    [Test] procedure DigitoGS1SoAceitaDigitos;
    [Test] procedure EAN13TemAsBarrasDeReferencia;
    [Test] procedure EAN8TemAsBarrasDeReferencia;
    [Test] procedure EANCalculaOuConfereOVerificador;
    [Test] procedure ITFTemAsBarrasDeReferencia;
    [Test] procedure ITFExigeDigitosAosPares;
    [Test] procedure Code39TemAsBarrasDeReferencia;
    [Test] procedure Code39NaoAlteraOsDados;
    [Test] procedure MargensEmBrancoDeCadaSimbologia;
  end;

  [TestFixture]
  TTestesCode128 = class
  private
    function Valores(const ADados: string): string;
    /// Lê os valores de volta, conferindo o verificador. Em AConjuntos vão os usados.
    function Decodificar(const AValores: TArray<Integer>; out AConjuntos: string): string;
  public
    [Test] procedure ExemploDeReferenciaDoVerificador;
    [Test] procedure SoDigitosUsamOConjuntoC;
    [Test] procedure MaiusculasUsamAEMinusculasB;
    [Test] procedure QuantidadeImparDeDigitosTrocaDeConjunto;
    [Test] procedure CaractereIsoladoUsaTrocaTemporaria;
    [Test] procedure ChaveComLetrasAlternaEntreAEC;
    [Test] procedure TodosOsCaracteresASCIIVoltamIguais;
    [Test] procedure MisturasAleatoriasVoltamIguais;
    [Test] procedure BarrasTemInicioEParadaDaNorma;
    [Test] procedure ForaDoASCIIGeraErro;
  end;

  [TestFixture]
  TTestesDesenhoDeCodigos = class
  private
    FRel: TRemalina;
    function Geometria: TGeometria;
    function Comando(AIndice: Integer = 0): TComando;
    /// O texto legível pedido ao pintor, com posição e avanço.
    function Escritos: string;
    function Conteudo(AExportar: Integer): string;
    function Vezes(const ATrecho, ATexto: string): Integer;
  public
    [Setup]
    procedure Preparar;
    [TearDown]
    procedure Limpar;

    [Test] procedure BarrasOcupamAAreaComAsMargens;
    [Test] procedure SemTextoAsBarrasVaoAteOFimDaArea;
    [Test] procedure TextoLegivelFicaCentralizadoNaUltimaLinha;
    [Test] procedure TextoMaisLargoQueOCodigoECondensado;
    [Test] procedure QRFicaQuadradoECentralizado;
    [Test] procedure BlocosDoQRReproduzemAMatriz;
    [Test] procedure ErrosNaoDeixamComandoNaPagina;
    [Test] procedure CodigoPequenoDemaisEAnotadoNosAvisos;
    [Test] procedure PDFPintaCadaCodigoDeUmaVez;
    [Test] procedure HTMLUsaUmCaminhoPorCodigo;
    [Test] procedure TelaDesenhaAsBarrasNosPixelsCertos;
    [Test] procedure TelaDesenhaOQRNosPixelsCertos;
    [Test] procedure TXTMostraSoOTextoLegivelCentralizado;
    [Test] procedure TXTAvisaOQueFicouDeFora;
  end;

implementation

type
  /// Anota só os blocos e os textos pedidos.
  TPintorTextos = class(TPintor)
  private
    FSaida: string;
  public
    procedure Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor); override;
    procedure PrepararTraco(AEspessura: Double; ACor: TCor); override;
    procedure Segmento(AX1, AY1, AX2, AY2: Double); override;
    procedure Contorno(AX, AY, ALargura, AAltura: Double); override;
    procedure Escrever(const ATexto: TTextoDesenhado); override;
    procedure Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double); override;
  end;

procedure Perto(AEsperado, AReal: Double);
begin
  Assert.IsTrue(SameValue(AEsperado, AReal, 0.000001),
    Format('esperado %g, veio %g', [AEsperado, AReal]));
end;

function N(AValor: Double): string;
var
  Formato: TFormatSettings;
begin
  Formato := TFormatSettings.Create;
  Formato.DecimalSeparator := '.';
  Result := FormatFloat('0.###', AValor, Formato);
end;

procedure TPintorTextos.Preencher(AX, AY, ALargura, AAltura: Double; ACor: TCor);
begin
end;

procedure TPintorTextos.PrepararTraco(AEspessura: Double; ACor: TCor);
begin
end;

procedure TPintorTextos.Segmento(AX1, AY1, AX2, AY2: Double);
begin
end;

procedure TPintorTextos.Contorno(AX, AY, ALargura, AAltura: Double);
begin
end;

procedure TPintorTextos.Escrever(const ATexto: TTextoDesenhado);
begin
  FSaida := FSaida + Format('[%s %s %s %s]', [ATexto.Texto, N(ATexto.X), N(ATexto.LinhaBase),
    N(ATexto.Avanco)]);
end;

procedure TPintorTextos.Imagem(AImagem: TImagem; AX, AY, ALargura, AAltura: Double);
begin
end;

{ TTestesBarras }

function TTestesBarras.Barras(ASimbologia: TSimbologia; const ADados: string): string;
begin
  Result := CodificarBarras(ASimbologia, ADados).ComoTexto;
end;

procedure TTestesBarras.Recusa(ASimbologia: TSimbologia; const ADados: string);
begin
  Assert.WillRaise(
    procedure
    begin
      CodificarBarras(ASimbologia, ADados);
    end, ERemalina, '"' + ADados + '"');
end;

procedure TTestesBarras.DigitoGS1ConfereComValoresDeReferencia;
begin
  Assert.AreEqual<Char>('7', DigitoVerificadorGS1('590123412345'));
  Assert.AreEqual<Char>('4', DigitoVerificadorGS1('9638507'));
  Assert.AreEqual<Char>('2', DigitoVerificadorGS1('1200000012345'));
  Assert.AreEqual<Char>('0', DigitoVerificadorGS1('000000000000'));
  Assert.AreEqual<Char>('7', DigitoVerificadorGS1('1'));
end;

procedure TTestesBarras.DigitoGS1SoAceitaDigitos;
begin
  Assert.WillRaise(
    procedure
    begin
      DigitoVerificadorGS1('12A');
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      DigitoVerificadorGS1('');
    end, ERemalina);
end;

procedure TTestesBarras.EAN13TemAsBarrasDeReferencia;
begin
  Assert.AreEqual('10100010110100111011001100100110111101001110101' +
    '010110011011011001000010101110010011101000100101', Barras(sbEAN13, '5901234123457'));
end;

procedure TTestesBarras.EAN8TemAsBarrasDeReferencia;
begin
  Assert.AreEqual('1010001011010111101111010110111010101001110111001010001001011100101',
    Barras(sbEAN8, '96385074'));
end;

procedure TTestesBarras.EANCalculaOuConfereOVerificador;
begin
  Assert.AreEqual('5901234123457', CodificarBarras(sbEAN13, '590123412345').Texto);
  Assert.AreEqual(Barras(sbEAN13, '5901234123457'), Barras(sbEAN13, '590123412345'));
  Assert.AreEqual('96385074', CodificarBarras(sbEAN8, '9638507').Texto);
  Recusa(sbEAN13, '5901234123458');
  Recusa(sbEAN13, '59012341234');
  Recusa(sbEAN13, '59012341234570');
  Recusa(sbEAN13, '59012341234A');
  Recusa(sbEAN13, '');
  Recusa(sbEAN8, '96385075');
  Recusa(sbEAN8, '963850');
end;

procedure TTestesBarras.ITFTemAsBarrasDeReferencia;
begin
  Assert.AreEqual('10101110100010101110001110111010001010001110100' +
    '0111000101010001010111000111010111010001110001011101', Barras(sbITF, '1234567890'));
end;

procedure TTestesBarras.ITFExigeDigitosAosPares;
begin
  Recusa(sbITF, '123');
  Recusa(sbITF, '12A4');
  Recusa(sbITF, '');
  // Início, dois pares de 18 módulos e fim.
  Assert.AreEqual<Integer>(4 + 2 * 18 + 5, Length(Barras(sbITF, '0042')));
end;

procedure TTestesBarras.Code39TemAsBarrasDeReferencia;
begin
  // Asterisco, "A", "1" e asterisco, com elementos largos de três módulos.
  Assert.AreEqual('100010111011101011101010001011101110100010101110100010111011101',
    Barras(sbCode39, 'A1'));
  // Cada caractere tem 15 módulos e é separado do seguinte por um espaço.
  Assert.AreEqual<Integer>(45 * 15 + 44, Length(Barras(sbCode39,
    '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%')));
end;

procedure TTestesBarras.Code39NaoAlteraOsDados;
begin
  Recusa(sbCode39, 'abc');
  Recusa(sbCode39, 'A*1');
  Recusa(sbCode39, 'AÇÃO');
  Recusa(sbCode39, '');
  Assert.IsTrue(CodificarBarras(sbCode39, 'AB 12').Texto = 'AB 12');
end;

procedure TTestesBarras.MargensEmBrancoDeCadaSimbologia;

  procedure Margens(ASimbologia: TSimbologia; const ADados: string;
    AEsquerda, ADireita: Integer);
  var
    Codigo: TCodigoDeBarras;
  begin
    Codigo := CodificarBarras(ASimbologia, ADados);
    Assert.AreEqual<Integer>(AEsquerda, Codigo.ZonaEsquerda);
    Assert.AreEqual<Integer>(ADireita, Codigo.ZonaDireita);
    Assert.AreEqual<Integer>(AEsquerda + Length(Codigo.Modulos) + ADireita,
      Codigo.TotalDeModulos);
    // Todo código começa e termina em barra.
    Assert.IsTrue(Codigo.Modulos[0] and Codigo.Modulos[High(Codigo.Modulos)]);
  end;

begin
  Margens(sbEAN13, '590123412345', 11, 7);
  Margens(sbEAN8, '9638507', 7, 7);
  Margens(sbCode128, 'Remalina', 10, 10);
  Margens(sbITF, '12', 10, 10);
  Margens(sbCode39, 'A', 10, 10);
end;

{ TTestesCode128 }

function TTestesCode128.Valores(const ADados: string): string;
var
  Valor: Integer;
begin
  Result := '';
  for Valor in ValoresCode128(ADados) do
  begin
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + IntToStr(Valor);
  end;
end;

function TTestesCode128.Decodificar(const AValores: TArray<Integer>;
  out AConjuntos: string): string;
var
  I, Valor, Soma: Integer;
  Conjunto, Vale: Char;
  Trocar: Boolean;
begin
  Assert.IsTrue(Length(AValores) >= 4, 'símbolos demais de menos');
  Assert.AreEqual<Integer>(106, AValores[High(AValores)], 'parada');
  Soma := AValores[0];
  for I := 1 to High(AValores) - 2 do
    Soma := Soma + I * AValores[I];
  Assert.AreEqual<Integer>(Soma mod 103, AValores[High(AValores) - 1], 'verificador');

  case AValores[0] of
    103: Conjunto := 'A';
    104: Conjunto := 'B';
    105: Conjunto := 'C';
  else
    raise Exception.Create('início inválido');
  end;
  AConjuntos := Conjunto;
  Result := '';
  Trocar := False;
  for I := 1 to High(AValores) - 2 do
  begin
    Valor := AValores[I];
    Vale := Conjunto;
    if Trocar then
    begin
      if Conjunto = 'A' then
        Vale := 'B'
      else
        Vale := 'A';
      Trocar := False;
    end;
    if (Vale = 'C') and (Valor < 100) then
      Result := Result + Format('%.2d', [Valor])
    else if (Vale <> 'C') and (Valor < 96) then
    begin
      if (Vale = 'A') and (Valor >= 64) then
        Result := Result + Char(Valor - 64)
      else
        Result := Result + Char(Valor + 32);
    end
    else
    begin
      if (Valor = 98) and (Conjunto <> 'C') then
        Trocar := True
      else
      begin
        case Valor of
          99: Conjunto := 'C';
          100: Conjunto := 'B';
          101: Conjunto := 'A';
        else
          Assert.Fail('valor sem sentido: ' + IntToStr(Valor));
        end;
        AConjuntos := AConjuntos + Conjunto;
      end;
    end;
  end;
end;

procedure TTestesCode128.ExemploDeReferenciaDoVerificador;
begin
  // Exemplo publicado de cálculo: verificador 54.
  Assert.AreEqual('103 48 42 42 17 18 19 35 54 106', Valores('PJJ123C'));
end;

procedure TTestesCode128.SoDigitosUsamOConjuntoC;
begin
  Assert.AreEqual('105 12 34 56 44 106', Valores('123456'));
  Assert.AreEqual('105 0 2 106', Valores('00'));
end;

procedure TTestesCode128.MaiusculasUsamAEMinusculasB;
var
  Conjuntos: string;
begin
  // Comparação com "=": maiúsculas e minúsculas precisam voltar como entraram.
  Assert.IsTrue(Decodificar(ValoresCode128('ABC'), Conjuntos) = 'ABC');
  Assert.AreEqual('A', Conjuntos);
  Assert.IsTrue(Decodificar(ValoresCode128('abc'), Conjuntos) = 'abc');
  Assert.AreEqual('B', Conjuntos);
end;

procedure TTestesCode128.QuantidadeImparDeDigitosTrocaDeConjunto;
var
  Conjuntos: string;
  Simbolos: TArray<Integer>;
begin
  Simbolos := ValoresCode128('1234567');
  Assert.AreEqual('1234567', Decodificar(Simbolos, Conjuntos));
  // Início, três pares, uma troca, o último dígito, verificador e parada.
  Assert.AreEqual<Integer>(8, Length(Simbolos));
end;

procedure TTestesCode128.CaractereIsoladoUsaTrocaTemporaria;
begin
  // Um controle no meio de minúsculas: 98 empresta o conjunto A só para ele.
  Assert.Contains(Valores('ab'#9'cd'), '66 98 73 67 68');
end;

procedure TTestesCode128.ChaveComLetrasAlternaEntreAEC;
const
  Chave = '992601ABCDE000000000550010000001231000000010';
var
  Conjuntos: string;
  Simbolos: TArray<Integer>;
begin
  Simbolos := ValoresCode128(Chave);
  Assert.AreEqual(Chave, Decodificar(Simbolos, Conjuntos));
  Assert.AreEqual('CAC', Copy(Conjuntos, 1, 3));
  Assert.AreEqual<Integer>(0, Pos('B', Conjuntos), Conjuntos);
  // Bem menos símbolos que um por caractere.
  Assert.IsTrue(Length(Simbolos) < 32, IntToStr(Length(Simbolos)));
end;

procedure TTestesCode128.TodosOsCaracteresASCIIVoltamIguais;
var
  Dados, Conjuntos: string;
  I: Integer;
begin
  Dados := '';
  for I := 0 to 127 do
    Dados := Dados + Char(I);
  Assert.IsTrue(Dados = Decodificar(ValoresCode128(Dados), Conjuntos));
end;

procedure TTestesCode128.MisturasAleatoriasVoltamIguais;
const
  Alfabeto = '0123456789012345678901234567890123456789ABCXYZ abcxyz-/'#9#10;
var
  Dados, Conjuntos: string;
  I, J, Semente: Integer;
begin
  Semente := RandSeed;
  try
    RandSeed := 128;
    for I := 1 to 500 do
    begin
      SetLength(Dados, 1 + Random(30));
      for J := 1 to Length(Dados) do
        Dados[J] := Alfabeto[1 + Random(Length(Alfabeto))];
      Assert.IsTrue(Dados = Decodificar(ValoresCode128(Dados), Conjuntos), Dados);
      // Nunca mais que dois símbolos por caractere.
      Assert.IsTrue(Length(ValoresCode128(Dados)) <= 2 * Length(Dados) + 3);
    end;
  finally
    RandSeed := Semente;
  end;
end;

procedure TTestesCode128.BarrasTemInicioEParadaDaNorma;
var
  Barras: string;
begin
  Barras := CodificarBarras(sbCode128, '12').ComoTexto;
  // Início C, um par, verificador (11 módulos cada) e parada (13).
  Assert.AreEqual<Integer>(3 * 11 + 13, Length(Barras));
  Assert.StartsWith('11010011100', Barras);
  Assert.EndsWith('1100011101011', Barras);
  Assert.StartsWith('11010000100', CodificarBarras(sbCode128, 'A').ComoTexto);
  Assert.StartsWith('11010010000', CodificarBarras(sbCode128, 'a').ComoTexto);
  // Controles não têm desenho no texto legível.
  Assert.IsTrue(CodificarBarras(sbCode128, 'a'#9'b').Texto = 'a b');
end;

procedure TTestesCode128.ForaDoASCIIGeraErro;
begin
  Assert.WillRaise(
    procedure
    begin
      ValoresCode128('ação');
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      ValoresCode128('');
    end, ERemalina);
end;

{ TTestesDesenhoDeCodigos }

procedure TTestesDesenhoDeCodigos.Preparar;
begin
  // Colunas de 7,2 e linhas de 12 pontos. O EAN-8 tem 81 módulos com as margens: em 45
  // colunas, cada um mede 4 pontos.
  FRel := TRemalina.Create;
  FRel.ConfigurarPagina(20, 60);
  FRel.Iniciar;
end;

procedure TTestesDesenhoDeCodigos.Limpar;
begin
  FreeAndNil(FRel);
end;

function TTestesDesenhoDeCodigos.Geometria: TGeometria;
begin
  Result := CalcularGeometria(FRel.Documento.Configuracao);
end;

function TTestesDesenhoDeCodigos.Comando(AIndice: Integer): TComando;
begin
  Result := FRel.Documento.Paginas[0].Comandos[AIndice];
end;

function TTestesDesenhoDeCodigos.Escritos: string;
var
  Pintor: TPintorTextos;
begin
  Pintor := TPintorTextos.Create;
  try
    DesenharPagina(FRel.Documento.Paginas[0], FRel.Documento.Configuracao, Geometria, 1, 1,
      Pintor);
    Result := Pintor.FSaida;
  finally
    Pintor.Free;
  end;
end;

/// 1: PDF sem compressão; 2: HTML.
function TTestesDesenhoDeCodigos.Conteudo(AExportar: Integer): string;
var
  Memoria: TMemoryStream;
  PDF: TExportadorPDF;
  HTML: TExportadorHTML;
  Bytes: TBytes;
begin
  FRel.Finalizar;
  Memoria := TMemoryStream.Create;
  try
    if AExportar = 1 then
    begin
      PDF := TExportadorPDF.Create;
      try
        PDF.Comprimir := False;
        PDF.Salvar(FRel.Documento, Memoria);
      finally
        PDF.Free;
      end;
    end
    else
    begin
      HTML := TExportadorHTML.Create;
      try
        HTML.Salvar(FRel.Documento, Memoria);
      finally
        HTML.Free;
      end;
    end;
    SetLength(Bytes, Memoria.Size);
    Move(Memoria.Memory^, Bytes[0], Memoria.Size);
    // O cabeçalho binário do PDF não é UTF-8: cada byte vira um caractere.
    if AExportar = 1 then
      Result := TEncoding.ANSI.GetString(Bytes)
    else
      Result := TEncoding.UTF8.GetString(Bytes);
  finally
    Memoria.Free;
  end;
end;

function TTestesDesenhoDeCodigos.Vezes(const ATrecho, ATexto: string): Integer;
var
  Posicao: Integer;
begin
  Result := 0;
  Posicao := Pos(ATrecho, ATexto);
  while Posicao > 0 do
  begin
    Inc(Result);
    Posicao := Pos(ATrecho, ATexto, Posicao + Length(ATrecho));
  end;
end;

procedure TTestesDesenhoDeCodigos.BarrasOcupamAAreaComAsMargens;
var
  Blocos: TArray<TBloco>;
begin
  FRel.CodigoDeBarras(2, 1, 5, 45, sbEAN8, '9638507');
  Perto(4, ModuloDasBarras(TComandoBarras(Comando), Geometria));
  Blocos := BlocosDasBarras(TComandoBarras(Comando), Geometria);
  // O EAN-8 tem 22 barras; a primeira vem depois de 7 módulos em branco.
  Assert.AreEqual<Integer>(22, Length(Blocos));
  Perto(28, Blocos[0].Esquerda);
  Perto(32, Blocos[0].Direita);
  Perto(45 * 7.2 - 28, Blocos[High(Blocos)].Direita);
  Perto(12, Blocos[0].Topo);
  // A quinta linha fica para o texto.
  Perto(48, Blocos[0].Base);
end;

procedure TTestesDesenhoDeCodigos.SemTextoAsBarrasVaoAteOFimDaArea;
var
  Blocos: TArray<TBloco>;
begin
  FRel.CodigoDeBarras(2, 1, 5, 45, sbEAN8, '9638507', False);
  Blocos := BlocosDasBarras(TComandoBarras(Comando), Geometria);
  Perto(60, Blocos[0].Base);
  Assert.AreEqual('', Escritos);
end;

procedure TTestesDesenhoDeCodigos.TextoLegivelFicaCentralizadoNaUltimaLinha;
begin
  FRel.CodigoDeBarras(2, 1, 5, 45, sbEAN8, '9638507');
  // Oito caracteres de 7,2 no meio de 324 pontos; linha de base na quinta linha.
  Assert.AreEqual('[96385074 133.2 57 7.2]', Escritos);
end;

procedure TTestesDesenhoDeCodigos.TextoMaisLargoQueOCodigoECondensado;
begin
  FRel.CodigoDeBarras(1, 1, 3, 10, sbCode128, '12345678901234567890');
  // Vinte caracteres em 72 pontos.
  Assert.AreEqual('[12345678901234567890 0 33 3.6]', Escritos);
end;

procedure TTestesDesenhoDeCodigos.QRFicaQuadradoECentralizado;
var
  Blocos: TArray<TBloco>;
  Modulo: Double;
begin
  // Área de 288 por 120 pontos: o lado do símbolo vem do menor, 120.
  FRel.QRCode(1, 1, 10, 40, '1');
  Modulo := ModuloDoQR(TComandoQR(Comando), Geometria);
  Perto(120 / 29, Modulo);
  Blocos := BlocosDoQR(TComandoQR(Comando), Geometria);
  // O primeiro bloco é o topo do localizador: sete módulos seguidos.
  Perto((288 - 21 * Modulo) / 2, Blocos[0].Esquerda);
  Perto(4 * Modulo, Blocos[0].Topo);
  Perto(7 * Modulo, Blocos[0].Direita - Blocos[0].Esquerda);
  Perto(Modulo, Blocos[0].Base - Blocos[0].Topo);
end;

procedure TTestesDesenhoDeCodigos.BlocosDoQRReproduzemAMatriz;
var
  Item: TComandoQR;
  Bloco: TBloco;
  Modulo, Esquerda, Topo: Double;
  X, Y, Escuros, Cobertos: Integer;
begin
  FRel.QRCode(1, 1, 20, 40, 'Remalina, dados fictícios');
  Item := TComandoQR(Comando);
  Modulo := ModuloDoQR(Item, Geometria);
  Esquerda := (40 * 7.2 - Item.Matriz.Tamanho * Modulo) / 2;
  Topo := (20 * 12 - Item.Matriz.Tamanho * Modulo) / 2;
  Cobertos := 0;
  for Bloco in BlocosDoQR(Item, Geometria) do
  begin
    Y := Round((Bloco.Topo - Topo) / Modulo);
    for X := Round((Bloco.Esquerda - Esquerda) / Modulo) to
      Round((Bloco.Direita - Esquerda) / Modulo) - 1 do
    begin
      Assert.IsTrue(Item.Matriz.Escuro(X, Y));
      Inc(Cobertos);
    end;
  end;
  Escuros := 0;
  for Y := 0 to Item.Matriz.Tamanho - 1 do
    for X := 0 to Item.Matriz.Tamanho - 1 do
      if Item.Matriz.Escuro(X, Y) then
        Inc(Escuros);
  Assert.AreEqual<Integer>(Escuros, Cobertos);
end;

procedure TTestesDesenhoDeCodigos.ErrosNaoDeixamComandoNaPagina;

  procedure Recusa(const AAcao: TTestLocalMethod; const AMotivo: string);
  begin
    Assert.WillRaise(AAcao, ERemalina, AMotivo);
  end;

begin
  Recusa(
    procedure
    begin
      FRel.CodigoDeBarras(1, 1, 3, 45, sbEAN13, '123');
    end, 'dados curtos');
  Recusa(
    procedure
    begin
      FRel.CodigoDeBarras(1, 1, 1, 45, sbEAN8, '9638507');
    end, 'texto sem linha para ele');
  Recusa(
    procedure
    begin
      FRel.CodigoDeBarras(1, 1, 3, 61, sbEAN8, '9638507');
    end, 'fora da página');
  Recusa(
    procedure
    begin
      FRel.QRCode(1, 1, 10, 10, '');
    end, 'QR sem dados');
  Recusa(
    procedure
    begin
      FRel.QRCode(1, 1, 21, 10, '1');
    end, 'QR fora da página');
  Assert.AreEqual<Integer>(0, FRel.Documento.Paginas[0].Comandos.Count);
  // Sem o texto, uma linha basta.
  FRel.CodigoDeBarras(1, 1, 1, 45, sbEAN8, '9638507', False);
  Assert.AreEqual<Integer>(1, FRel.Documento.Paginas[0].Comandos.Count);
end;

procedure TTestesDesenhoDeCodigos.CodigoPequenoDemaisEAnotadoNosAvisos;
begin
  FRel.CodigoDeBarras(1, 1, 3, 45, sbEAN8, '9638507');
  FRel.QRCode(4, 1, 13, 20, '1');
  Assert.AreEqual<Integer>(0, FRel.Avisos.Count, FRel.Avisos.Text);
  // 81 módulos em 5 colunas: 0,16 mm cada.
  FRel.CodigoDeBarras(1, 50, 3, 54, sbEAN8, '9638507');
  Assert.AreEqual<Integer>(1, FRel.Avisos.Count);
  Assert.Contains(FRel.Avisos[0], 'código de barras com módulo de 0,16 mm');
  // 29 módulos em uma linha: 0,15 mm cada.
  FRel.QRCode(15, 1, 15, 20, '1');
  Assert.AreEqual<Integer>(2, FRel.Avisos.Count);
  Assert.Contains(FRel.Avisos[1], 'QR Code com módulo de 0,15 mm');
end;

procedure TTestesDesenhoDeCodigos.PDFPintaCadaCodigoDeUmaVez;
var
  PDF: string;
begin
  FRel.CodigoDeBarras(2, 1, 5, 45, sbEAN8, '9638507', False, corAzul);
  PDF := Conteudo(1);
  // Um retângulo por barra e um único preenchimento.
  Assert.AreEqual<Integer>(22, Vezes(' re'#10, PDF));
  Assert.AreEqual<Integer>(1, Vezes(' re'#10'f'#10, PDF));
  Assert.Contains(PDF, '0 0.2 0.627 rg'#10'28 -60 4 48 re'#10);
end;

procedure TTestesDesenhoDeCodigos.HTMLUsaUmCaminhoPorCodigo;
var
  HTML: string;
begin
  FRel.CodigoDeBarras(2, 1, 5, 45, sbEAN8, '9638507');
  FRel.QRCode(6, 1, 20, 30, '1', qrM, corVerde);
  HTML := Conteudo(2);
  Assert.AreEqual<Integer>(2, Vezes('<path ', HTML));
  Assert.Contains(HTML, '<path fill="#000000" d="M28 12H32V48H28ZM');
  Assert.Contains(HTML, '<path fill="#007A33"');
  Assert.Contains(HTML, '>96385074</text>');
end;

procedure TTestesDesenhoDeCodigos.TelaDesenhaAsBarrasNosPixelsCertos;
var
  Imagem: Vcl.Graphics.TBitmap;
  Codigo: TCodigoDeBarras;
  I, X: Integer;
  Lidas, Esperadas: string;
begin
  FRel.CodigoDeBarras(1, 1, 3, 45, sbEAN8, '9638507');
  FRel.Finalizar;
  Codigo := TComandoBarras(Comando).Codigo;
  Imagem := Vcl.Graphics.TBitmap.Create;
  try
    Imagem.PixelFormat := pf32bit;
    // Um pixel por ponto: módulos de 4 pixels, a partir da margem de 18.
    Imagem.SetSize(468, 276);
    DesenharPaginaGDI(Imagem.Canvas.Handle, FRel.Documento, 0, 0, 0, 1);
    Lidas := '';
    for I := 0 to Codigo.TotalDeModulos - 1 do
    begin
      X := 18 + 4 * I;
      // Os quatro pixels do módulo têm a mesma cor.
      Assert.AreEqual<Integer>(Imagem.Canvas.Pixels[X, 30], Imagem.Canvas.Pixels[X + 3, 30],
        'módulo ' + IntToStr(I));
      if Imagem.Canvas.Pixels[X + 1, 30] = clBlack then
        Lidas := Lidas + '1'
      else
        Lidas := Lidas + '0';
    end;
  finally
    Imagem.Free;
  end;
  Esperadas := StringOfChar('0', 7) + Codigo.ComoTexto + StringOfChar('0', 7);
  Assert.AreEqual(Esperadas, Lidas);
end;

procedure TTestesDesenhoDeCodigos.TelaDesenhaOQRNosPixelsCertos;
var
  Imagem: Vcl.Graphics.TBitmap;
  Matriz: TMatrizQR;
  X, Y: Integer;
begin
  // 29 módulos em 72 pontos (10 colunas), a 2 pixels por ponto: quase 5 pixels cada.
  FRel.QRCode(1, 1, 10, 10, '1');
  FRel.Finalizar;
  Matriz := TComandoQR(Comando).Matriz;
  Imagem := Vcl.Graphics.TBitmap.Create;
  try
    Imagem.PixelFormat := pf32bit;
    Imagem.SetSize(936, 552);
    DesenharPaginaGDI(Imagem.Canvas.Handle, FRel.Documento, 0, 0, 0, 2);
    // Módulos de 72 / 29 pontos, centralizados nas 10 linhas de 12 pontos.
    for Y := 0 to Matriz.Tamanho - 1 do
      for X := 0 to Matriz.Tamanho - 1 do
        Assert.AreEqual(Matriz.Escuro(X, Y), Imagem.Canvas.Pixels[
          Round(2 * (18 + (4 + X + 0.5) * 72 / 29)),
          Round(2 * (18 + 24 + (4 + Y + 0.5) * 72 / 29))] = clBlack,
          Format('módulo %d,%d', [X, Y]));
  finally
    Imagem.Free;
  end;
end;

procedure TTestesDesenhoDeCodigos.TXTMostraSoOTextoLegivelCentralizado;
var
  TXT: TExportadorTXT;
begin
  FRel.CodigoDeBarras(1, 11, 3, 30, sbEAN8, '9638507');
  // Mais largo que a área: começa na primeira coluna dela.
  FRel.CodigoDeBarras(4, 5, 5, 8, sbCode39, 'REMALINA', True);
  FRel.Finalizar;
  TXT := TExportadorTXT.Create;
  try
    Assert.AreEqual(#13#10#13#10 + StringOfChar(' ', 16) + '96385074'#13#10#13#10 +
      '    REMALINA'#13#10, TXT.Gerar(FRel.Documento));
    Assert.AreEqual<Integer>(0, TXT.Avisos.Count);
  finally
    TXT.Free;
  end;
end;

procedure TTestesDesenhoDeCodigos.TXTAvisaOQueFicouDeFora;
var
  TXT: TExportadorTXT;
begin
  FRel.Texto(1, 1, 'antes');
  FRel.CodigoDeBarras(2, 1, 4, 45, sbEAN8, '9638507', False);
  FRel.QRCode(5, 1, 18, 30, 'não aparece');
  FRel.Finalizar;
  TXT := TExportadorTXT.Create;
  try
    Assert.AreEqual('antes'#13#10, TXT.Gerar(FRel.Documento));
    Assert.AreEqual<Integer>(2, TXT.Avisos.Count);
    Assert.AreEqual('Página 1, linha 2: código de barras sem texto legível não aparece no TXT.',
      TXT.Avisos[0]);
    Assert.AreEqual('Página 1, linha 5: QR Code não aparece no TXT.', TXT.Avisos[1]);
  finally
    TXT.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesBarras);
  TDUnitX.RegisterTestFixture(TTestesCode128);
  TDUnitX.RegisterTestFixture(TTestesDesenhoDeCodigos);

end.
