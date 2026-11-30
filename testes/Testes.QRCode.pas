/// Gerador de QR Code. Os valores de referência são os dos exemplos da norma e símbolos
/// conferidos, módulo a módulo, com o codificador do ZXing (projeto de código aberto).
unit Testes.QRCode;

interface

uses
  System.SysUtils, System.Hash,
  DUnitX.TestFramework,
  Remalina.Tipos, Remalina.QRCode;

type
  [TestFixture]
  TTestesQRCode = class
  private
    function Desenho(const AMatriz: TMatrizQR): string;
    function Resumo(const AMatriz: TMatrizQR): string;
    function Cabe(const ADados: string; ANivel: TNivelQR; AVersaoMinima: Integer = 1): Boolean;
  public
    [Test] procedure DadosConferemComOValorDeReferencia;
    [Test] procedure CorrecaoDeErrosConfereComOValorDeReferencia;
    [Test] procedure BitsDeFormatoConferemComATabela;
    [Test] procedure BitsDeVersaoConferemComATabela;
    [Test] procedure SimboloAlfanumericoDeReferencia;
    [Test] procedure SimboloComAcentosDeReferencia;
    [Test] procedure SimbolosGrandesDeReferencia;
    [Test] procedure CapacidadesDaNorma;
    [Test] procedure ModoEscolhidoPelosDados;
    [Test] procedure AcentosSaoDeclaradosComoUTF8;
    [Test] procedure VersaoCresceComOsDadosEComONivel;
    [Test] procedure VersaoMinimaERespeitada;
    [Test] procedure PadroesFixosEmTodasAsVersoes;
    [Test] procedure MascaraAutomaticaEDeterministica;
    [Test] procedure ParametrosInvalidosGeramErro;
  end;

implementation

function TTestesQRCode.Desenho(const AMatriz: TMatrizQR): string;
var
  X, Y: Integer;
begin
  Result := '';
  for Y := 0 to AMatriz.Tamanho - 1 do
  begin
    for X := 0 to AMatriz.Tamanho - 1 do
      if AMatriz.Escuro(X, Y) then
        Result := Result + '#'
      else
        Result := Result + '.';
    Result := Result + '|';
  end;
end;

function TTestesQRCode.Resumo(const AMatriz: TMatrizQR): string;
var
  X, Y: Integer;
  Texto: TStringBuilder;
begin
  Texto := TStringBuilder.Create;
  try
    for Y := 0 to AMatriz.Tamanho - 1 do
      for X := 0 to AMatriz.Tamanho - 1 do
        if AMatriz.Escuro(X, Y) then
          Texto.Append('1')
        else
          Texto.Append('0');
    Result := LowerCase(THashSHA1.GetHashString(Texto.ToString));
  finally
    Texto.Free;
  end;
end;

function TTestesQRCode.Cabe(const ADados: string; ANivel: TNivelQR;
  AVersaoMinima: Integer): Boolean;
var
  Versao: Integer;
begin
  try
    DadosDoQR(ADados, ANivel, AVersaoMinima, Versao);
    Result := True;
  except
    on ERemalina do
      Result := False;
  end;
end;

procedure TTestesQRCode.DadosConferemComOValorDeReferencia;
const
  Esperado: array[0..15] of Byte = (32, 91, 11, 120, 209, 114, 220, 77, 67, 64, 236, 17, 236,
    17, 236, 17);
var
  Dados: TBytes;
  Versao, I: Integer;
begin
  Dados := DadosDoQR('HELLO WORLD', qrM, 1, Versao);
  Assert.AreEqual<Integer>(1, Versao);
  Assert.AreEqual<Integer>(Length(Esperado), Length(Dados));
  for I := 0 to High(Esperado) do
    Assert.AreEqual<Integer>(Esperado[I], Dados[I], 'byte ' + IntToStr(I));
end;

procedure TTestesQRCode.CorrecaoDeErrosConfereComOValorDeReferencia;
const
  Esperado: array[0..9] of Byte = (196, 35, 39, 119, 235, 215, 231, 226, 93, 23);
var
  Correcao: TBytes;
  Versao, I: Integer;
begin
  Correcao := CorrecaoDeErrosQR(DadosDoQR('HELLO WORLD', qrM, 1, Versao), 10);
  Assert.AreEqual<Integer>(Length(Esperado), Length(Correcao));
  for I := 0 to High(Esperado) do
    Assert.AreEqual<Integer>(Esperado[I], Correcao[I], 'byte ' + IntToStr(I));
end;

procedure TTestesQRCode.BitsDeFormatoConferemComATabela;
begin
  Assert.AreEqual<Integer>($77C4, BitsDeFormatoQR(qrL, 0));
  Assert.AreEqual<Integer>($5412, BitsDeFormatoQR(qrM, 0));
  Assert.AreEqual<Integer>($662F, BitsDeFormatoQR(qrL, 4));
  Assert.AreEqual<Integer>($083B, BitsDeFormatoQR(qrH, 7));
end;

procedure TTestesQRCode.BitsDeVersaoConferemComATabela;
begin
  Assert.AreEqual<Integer>($07C94, BitsDeVersaoQR(7));
  Assert.AreEqual<Integer>($28C69, BitsDeVersaoQR(40));
end;

procedure TTestesQRCode.SimboloAlfanumericoDeReferencia;
const
  Esperado: array[0..20] of string = (
    '#######...#.#.#######',
    '#.....#.###...#.....#',
    '#.###.#...#.#.#.###.#',
    '#.###.#...#.#.#.###.#',
    '#.###.#.#.###.#.###.#',
    '#.....#..###..#.....#',
    '#######.#.#.#.#######',
    '.....................',
    '#.#.#.#..#..#...#..#.',
    '.####...#..#....#...#',
    '...#######.#..#.##...',
    '####.#.##..###.#.###.',
    '.#..####.#.#..###.#.#',
    '........#.#...#...#.#',
    '#######.....#..#.##..',
    '#.....#..##...##.#...',
    '#.###.#.##..#.#######',
    '#.###.#...##.#.#...#.',
    '#.###.#.####.###.#..#',
    '#.....#....###...#.##',
    '#######.##.#.###....#');
var
  Matriz: TMatrizQR;
begin
  Matriz := GerarQRCode('HELLO WORLD', qrM, 0);
  Assert.AreEqual<Integer>(21, Matriz.Tamanho);
  Assert.AreEqual(string.Join('|', Esperado) + '|', Desenho(Matriz));
end;

procedure TTestesQRCode.SimboloComAcentosDeReferencia;
const
  Esperado: array[0..20] of string = (
    '#######..#..#.#######',
    '#.....#.#..#..#.....#',
    '#.###.#..#....#.###.#',
    '#.###.#.#..#..#.###.#',
    '#.###.#...###.#.###.#',
    '#.....#.###.#.#.....#',
    '#######.#.#.#.#######',
    '..........###........',
    '#####.####..##.#.#.#.',
    '.#.###.#.#..#...###.#',
    '...##.#..###....#..#.',
    '#...##...#.....##.#..',
    '#.....#.#..#.....##..',
    '........#######.##...',
    '#######.###.#.##..##.',
    '#.....#...#######.#.#',
    '#.###.#.##..#..###..#',
    '#.###.#.###.#...#..#.',
    '#.###.#.#..#.#.#.....',
    '#.....#.#......#.####',
    '#######.#..#.#..##.#.');
begin
  Assert.AreEqual(string.Join('|', Esperado) + '|', Desenho(GerarQRCode('ação', qrL, 2)));
end;

procedure TTestesQRCode.SimbolosGrandesDeReferencia;

  function Repetir(const ATexto: string; AVezes: Integer): string;
  var
    I: Integer;
  begin
    Result := '';
    for I := 1 to AVezes do
      Result := Result + ATexto;
  end;

begin
  // Vários blocos, campo de versão, muitos alinhamentos e a versão 32, de espaçamento próprio.
  Assert.AreEqual('0add78fae62799c9766b1fd80cec97ac32ff0d30',
    Resumo(GerarQRCode(Repetir('0123456789', 15), qrQ, 3, 7)));
  Assert.AreEqual('df624971feae5b0ab99315d3376da2e30408fe95',
    Resumo(GerarQRCode(Repetir('REMALINA ', 30), qrM, 5, 15)));
  Assert.AreEqual('533507aa0513dc94f0f5b81120cb69f0eeaa8a62',
    Resumo(GerarQRCode(Repetir('abcdefghij', 150), qrL, 1, 32)));
  Assert.AreEqual('c3f4de92b5030dd8e1f95038a2da2eb6643a6d66',
    Resumo(GerarQRCode(Repetir('0123456789', 300), qrH, 6, 40)));
end;

procedure TTestesQRCode.CapacidadesDaNorma;

  procedure Limite(ACaractere: Char; ANivel: TNivelQR; AVersao, AMaximo: Integer);
  var
    Versao: Integer;
  begin
    DadosDoQR(StringOfChar(ACaractere, AMaximo), ANivel, AVersao, Versao);
    Assert.AreEqual<Integer>(AVersao, Versao, Format('%d "%s" na versão %d',
      [AMaximo, string(ACaractere), AVersao]));
    if AVersao = 40 then
      Assert.IsFalse(Cabe(StringOfChar(ACaractere, AMaximo + 1), ANivel))
    else
    begin
      DadosDoQR(StringOfChar(ACaractere, AMaximo + 1), ANivel, AVersao, Versao);
      Assert.AreEqual<Integer>(AVersao + 1, Versao);
    end;
  end;

begin
  Limite('1', qrL, 1, 41);
  Limite('1', qrH, 1, 17);
  Limite('A', qrL, 1, 25);
  Limite('a', qrL, 1, 17);
  Limite('1', qrL, 40, 7089);
  Limite('1', qrH, 40, 3057);
  Limite('A', qrL, 40, 4296);
  Limite('a', qrL, 40, 2953);
  Limite('a', qrH, 40, 1273);
end;

procedure TTestesQRCode.ModoEscolhidoPelosDados;

  function Modo(const ADados: string): Integer;
  var
    Versao: Integer;
  begin
    // Os quatro primeiros bits informam o modo.
    Result := DadosDoQR(ADados, qrM, 1, Versao)[0] shr 4;
  end;

begin
  Assert.AreEqual<Integer>(1, Modo('0123456789'));
  Assert.AreEqual<Integer>(2, Modo('ABC 123 $%*+-./:'));
  Assert.AreEqual<Integer>(4, Modo('abc'));
  Assert.AreEqual<Integer>(4, Modo('A;B'));
end;

procedure TTestesQRCode.AcentosSaoDeclaradosComoUTF8;
var
  Dados: TBytes;
  Versao: Integer;
begin
  Dados := DadosDoQR('é', qrM, 1, Versao);
  // Modo ECI (0111), conjunto 26 (UTF-8), modo bytes (0100), 2 bytes: C3 A9.
  Assert.AreEqual<Integer>($71, Dados[0]);
  Assert.AreEqual<Integer>($A4, Dados[1]);
  Assert.AreEqual<Integer>($02, Dados[2]);
  Assert.AreEqual<Integer>($C3, Dados[3]);
  Assert.AreEqual<Integer>($A9, Dados[4]);
end;

procedure TTestesQRCode.VersaoCresceComOsDadosEComONivel;
begin
  Assert.AreEqual<Integer>(1, GerarQRCode(StringOfChar('a', 14), qrM).Versao);
  Assert.AreEqual<Integer>(2, GerarQRCode(StringOfChar('a', 15), qrM).Versao);
  Assert.AreEqual<Integer>(2, GerarQRCode(StringOfChar('a', 14), qrQ).Versao);
  Assert.IsTrue(GerarQRCode(StringOfChar('a', 100), qrH).Tamanho >
    GerarQRCode(StringOfChar('a', 100), qrL).Tamanho);
end;

procedure TTestesQRCode.VersaoMinimaERespeitada;
var
  Matriz: TMatrizQR;
begin
  Matriz := GerarQRCode('1', qrM, -1, 10);
  Assert.AreEqual<Integer>(10, Matriz.Versao);
  Assert.AreEqual<Integer>(57, Matriz.Tamanho);
  Assert.IsTrue(Matriz.Nivel = qrM);
end;

procedure TTestesQRCode.PadroesFixosEmTodasAsVersoes;
var
  Versao, I, N: Integer;
  Nivel: TNivelQR;
  Matriz: TMatrizQR;

  // Um localizador de 7 por 7: moldura escura, faixa clara e miolo escuro.
  procedure Localizador(AColuna, ALinha: Integer);
  var
    X, Y, Distancia: Integer;
  begin
    for Y := 0 to 6 do
      for X := 0 to 6 do
      begin
        Distancia := Abs(X - 3);
        if Abs(Y - 3) > Distancia then
          Distancia := Abs(Y - 3);
        Assert.AreEqual(Distancia <> 2, Matriz.Escuro(AColuna + X, ALinha + Y),
          Format('versão %d, localizador em %d,%d', [Versao, AColuna + X, ALinha + Y]));
      end;
  end;

begin
  for Versao := 1 to 40 do
    for Nivel := Low(TNivelQR) to High(TNivelQR) do
    begin
      Matriz := GerarQRCode('REMALINA', Nivel, -1, Versao);
      N := Matriz.Tamanho;
      Assert.AreEqual<Integer>(4 * Versao + 17, N);
      Localizador(0, 0);
      Localizador(N - 7, 0);
      Localizador(0, N - 7);
      for I := 8 to N - 9 do
      begin
        Assert.AreEqual(not Odd(I), Matriz.Escuro(I, 6), 'sincronismo horizontal');
        Assert.AreEqual(not Odd(I), Matriz.Escuro(6, I), 'sincronismo vertical');
      end;
      Assert.IsTrue(Matriz.Escuro(8, N - 8), 'módulo sempre escuro');
    end;
end;

procedure TTestesQRCode.MascaraAutomaticaEDeterministica;
var
  Primeira, Segunda: TMatrizQR;
begin
  Primeira := GerarQRCode('Remalina, dados fictícios', qrM);
  Segunda := GerarQRCode('Remalina, dados fictícios', qrM);
  Assert.IsTrue((Primeira.Mascara >= 0) and (Primeira.Mascara <= 7));
  Assert.AreEqual(Desenho(Primeira), Desenho(Segunda));
  // A máscara escolhida produz o mesmo símbolo quando pedida de forma explícita.
  Assert.AreEqual(Desenho(Primeira),
    Desenho(GerarQRCode('Remalina, dados fictícios', qrM, Primeira.Mascara)));
end;

procedure TTestesQRCode.ParametrosInvalidosGeramErro;
begin
  Assert.WillRaise(
    procedure
    begin
      GerarQRCode('', qrM);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      GerarQRCode('1', qrM, 8);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      GerarQRCode('1', qrM, -1, 41);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      BitsDeVersaoQR(6);
    end, ERemalina);
  Assert.WillRaise(
    procedure
    begin
      GerarQRCode('1', qrM).Escuro(21, 0);
    end, ERemalina);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestesQRCode);

end.
