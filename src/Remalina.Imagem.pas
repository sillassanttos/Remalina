/// Imagens do relatório (PNG e JPEG), lidas sem VCL e sem bibliotecas externas.
///
/// O PNG é decodificado aqui. O JPEG não precisa: o PDF e o HTML recebem o arquivo original,
/// e daqui saem só as medidas.
unit Remalina.Imagem;

interface

uses
  System.SysUtils, System.Classes, System.ZLib,
  Remalina.Tipos;

const
  /// Limite de pixels de uma imagem, para um arquivo estranho não esgotar a memória.
  MaximoDePixels = 25000000;

type
  TFormatoImagem = (fiPNG, fiJPEG);

  TImagem = class
  private
    FDados: TBytes;
    FFormato: TFormatoImagem;
    FLargura: Integer;
    FAltura: Integer;
    FComponentes: Integer;
    FPixels: TBytes;
    FTemTransparencia: Boolean;
    procedure DefinirTamanho(ALargura, AAltura: Cardinal);
    procedure LerPNG;
    procedure LerJPEG;
  public
    /// Recebe o conteúdo de um arquivo PNG ou JPEG. Gera ERemalina se não for possível usá-lo.
    constructor Create(const ADados: TBytes);
    function MesmosDados(const ADados: TBytes): Boolean;
    /// O arquivo original.
    property Dados: TBytes read FDados;
    property Formato: TFormatoImagem read FFormato;
    /// Medidas em pixels.
    property Largura: Integer read FLargura;
    property Altura: Integer read FAltura;
    /// Só no JPEG: 1 (tons de cinza) ou 3 (colorido).
    property Componentes: Integer read FComponentes;
    /// Só no PNG: 4 bytes por pixel (azul, verde, vermelho e opacidade), linha por linha,
    /// de cima para baixo.
    property Pixels: TBytes read FPixels;
    /// Só no PNG: algum pixel não é totalmente opaco.
    property TemTransparencia: Boolean read FTemTransparencia;
  end;

implementation

const
  AssinaturaPNG: array[0..7] of Byte = ($89, $50, $4E, $47, $0D, $0A, $1A, $0A);

procedure Invalida(const AMotivo: string);
begin
  raise ERemalina.Create('Imagem não aceita: ' + AMotivo);
end;

function LerPalavra(const ADados: TBytes; APosicao: Integer): Cardinal;
begin
  Result := (Cardinal(ADados[APosicao]) shl 8) or ADados[APosicao + 1];
end;

function LerDupla(const ADados: TBytes; APosicao: Integer): Cardinal;
begin
  Result := (LerPalavra(ADados, APosicao) shl 16) or LerPalavra(ADados, APosicao + 2);
end;

constructor TImagem.Create(const ADados: TBytes);
begin
  inherited Create;
  // Cópia própria: o vetor de quem chamou pode mudar depois.
  FDados := Copy(ADados);
  if (Length(FDados) >= 8) and CompareMem(@FDados[0], @AssinaturaPNG[0], 8) then
  begin
    FFormato := fiPNG;
    LerPNG;
  end
  else if (Length(FDados) >= 4) and (FDados[0] = $FF) and (FDados[1] = $D8) then
  begin
    FFormato := fiJPEG;
    LerJPEG;
  end
  else
    Invalida('use um arquivo PNG ou JPEG.');
end;

function TImagem.MesmosDados(const ADados: TBytes): Boolean;
begin
  Result := (Length(ADados) = Length(FDados)) and
    CompareMem(@ADados[0], @FDados[0], Length(FDados));
end;

procedure TImagem.DefinirTamanho(ALargura, AAltura: Cardinal);
begin
  if (ALargura = 0) or (AAltura = 0) then
    Invalida('largura ou altura igual a zero.');
  if UInt64(ALargura) * AAltura > MaximoDePixels then
    Invalida(Format('grande demais (%u x %u pixels).', [ALargura, AAltura]));
  FLargura := ALargura;
  FAltura := AAltura;
end;

procedure TImagem.LerJPEG;
var
  Posicao, Tamanho: Integer;
  Marca: Byte;
begin
  // Percorre os marcadores até o quadro (SOF), que traz as medidas.
  Posicao := 2;
  while Posicao + 1 < Length(FDados) do
  begin
    if FDados[Posicao] <> $FF then
      Invalida('JPEG corrompido.');
    Marca := FDados[Posicao + 1];
    if Marca = $FF then
    begin
      Inc(Posicao);
      Continue;
    end;
    Inc(Posicao, 2);
    if (Marca = $01) or ((Marca >= $D0) and (Marca <= $D7)) then
      Continue;
    // Fim da imagem ou início dos dados sem ter passado pelo quadro.
    if (Marca = $D9) or (Marca = $DA) then
      Break;
    if Posicao + 2 > Length(FDados) then
      Break;
    Tamanho := LerPalavra(FDados, Posicao);
    if (Tamanho < 2) or (Posicao + Tamanho > Length(FDados)) then
      Invalida('JPEG incompleto.');

    // C4, C8 e CC não são quadros.
    if (Marca >= $C0) and (Marca <= $CF) and (Marca <> $C4) and (Marca <> $C8) and
      (Marca <> $CC) then
    begin
      if Marca > $C2 then
        Invalida('tipo de JPEG não suportado.');
      if (Tamanho < 8) or (FDados[Posicao + 2] <> 8) then
        Invalida('o JPEG precisa ter 8 bits por componente.');
      DefinirTamanho(LerPalavra(FDados, Posicao + 5), LerPalavra(FDados, Posicao + 3));
      FComponentes := FDados[Posicao + 7];
      if (FComponentes <> 1) and (FComponentes <> 3) then
        Invalida('JPEG em CMYK não é suportado: salve em RGB ou tons de cinza.');
      Exit;
    end;
    Inc(Posicao, Tamanho);
  end;
  Invalida('JPEG incompleto.');
end;

procedure TImagem.LerPNG;
const
  // Passagens do entrelaçamento Adam7.
  InicioX: array[0..6] of Integer = (0, 4, 0, 2, 0, 1, 0);
  InicioY: array[0..6] of Integer = (0, 0, 4, 0, 2, 0, 1);
  PassoX: array[0..6] of Integer = (8, 8, 4, 4, 2, 2, 1);
  PassoY: array[0..6] of Integer = (8, 8, 8, 4, 4, 2, 2);
var
  Profundidade, TipoDeCor, Entrelacado: Integer;
  BitsPorPixel: Integer;
  Paleta, Transparencia, Linhas: TBytes;
  Comprimido: TMemoryStream;
  Posicao: Integer;

  procedure LerBlocos;
  var
    Tamanho: Cardinal;
    Tipo: string;
    Inicio: Integer;
    TemCabecalho, Terminou: Boolean;
  begin
    TemCabecalho := False;
    Terminou := False;
    Posicao := 8;
    while not Terminou do
    begin
      // Cada bloco: tamanho, tipo, dados e verificação.
      if Posicao + 12 > Length(FDados) then
        Invalida('PNG incompleto.');
      Tamanho := LerDupla(FDados, Posicao);
      if Int64(Posicao) + 12 + Tamanho > Length(FDados) then
        Invalida('PNG incompleto.');
      Tipo := Char(FDados[Posicao + 4]) + Char(FDados[Posicao + 5]) +
        Char(FDados[Posicao + 6]) + Char(FDados[Posicao + 7]);
      Inicio := Posicao + 8;

      if Tipo = 'IHDR' then
      begin
        if TemCabecalho or (Tamanho <> 13) then
          Invalida('PNG corrompido.');
        TemCabecalho := True;
        DefinirTamanho(LerDupla(FDados, Inicio), LerDupla(FDados, Inicio + 4));
        Profundidade := FDados[Inicio + 8];
        TipoDeCor := FDados[Inicio + 9];
        Entrelacado := FDados[Inicio + 12];
        if (FDados[Inicio + 10] <> 0) or (FDados[Inicio + 11] <> 0) or (Entrelacado > 1) then
          Invalida('PNG com método desconhecido.');
      end
      else if not TemCabecalho then
        Invalida('PNG corrompido.')
      else if Tipo = 'PLTE' then
      begin
        if (Tamanho = 0) or (Tamanho > 768) or (Tamanho mod 3 <> 0) then
          Invalida('paleta do PNG inválida.');
        Paleta := Copy(FDados, Inicio, Tamanho);
      end
      else if Tipo = 'tRNS' then
        Transparencia := Copy(FDados, Inicio, Tamanho)
      else if Tipo = 'IDAT' then
      begin
        if Tamanho > 0 then
          Comprimido.WriteBuffer(FDados[Inicio], Tamanho);
      end
      else if Tipo = 'IEND' then
        Terminou := True;

      Inc(Posicao, 12 + Integer(Tamanho));
    end;
  end;

  procedure ConferirFormato;
  var
    Canais: Integer;
    Valida: Boolean;
  begin
    Canais := 1;
    case TipoDeCor of
      0: Valida := (Profundidade = 1) or (Profundidade = 2) or (Profundidade = 4) or
           (Profundidade = 8) or (Profundidade = 16);
      2, 4, 6:
        begin
          Valida := (Profundidade = 8) or (Profundidade = 16);
          if TipoDeCor = 2 then
            Canais := 3
          else if TipoDeCor = 4 then
            Canais := 2
          else
            Canais := 4;
        end;
      3: Valida := (Profundidade = 1) or (Profundidade = 2) or (Profundidade = 4) or
           (Profundidade = 8);
    else
      Valida := False;
    end;
    if not Valida then
      Invalida('formato de cor do PNG desconhecido.');
    if (TipoDeCor = 3) and (Length(Paleta) = 0) then
      Invalida('PNG sem paleta.');
    BitsPorPixel := Canais * Profundidade;
  end;

  function LarguraDaPassagem(APassagem: Integer): Integer;
  begin
    if Entrelacado = 0 then
      Result := FLargura
    else
      Result := (FLargura - InicioX[APassagem] + PassoX[APassagem] - 1) div PassoX[APassagem];
  end;

  function AlturaDaPassagem(APassagem: Integer): Integer;
  begin
    if Entrelacado = 0 then
      Result := FAltura
    else
      Result := (FAltura - InicioY[APassagem] + PassoY[APassagem] - 1) div PassoY[APassagem];
  end;

  function BytesPorLinha(ALargura: Integer): Integer;
  begin
    Result := (ALargura * BitsPorPixel + 7) div 8;
  end;

  function UltimaPassagem: Integer;
  begin
    if Entrelacado = 0 then
      Result := 0
    else
      Result := 6;
  end;

  procedure Descomprimir;
  var
    Total, Lidos, Parte, Passagem: Integer;
    Descompressor: TZDecompressionStream;
  begin
    Total := 0;
    for Passagem := 0 to UltimaPassagem do
      if (LarguraDaPassagem(Passagem) > 0) and (AlturaDaPassagem(Passagem) > 0) then
        // Um byte a mais por linha: o tipo do filtro.
        Inc(Total, (BytesPorLinha(LarguraDaPassagem(Passagem)) + 1) * AlturaDaPassagem(Passagem));

    if Comprimido.Size = 0 then
      Invalida('PNG sem dados.');
    SetLength(Linhas, Total);
    Comprimido.Position := 0;
    Lidos := 0;
    try
      Descompressor := TZDecompressionStream.Create(Comprimido);
      try
        repeat
          Parte := Descompressor.Read(Linhas[Lidos], Total - Lidos);
          Inc(Lidos, Parte);
        until (Parte <= 0) or (Lidos = Total);
      finally
        Descompressor.Free;
      end;
    except
      on EZLibError do
        Invalida('dados do PNG corrompidos.');
    end;
    if Lidos <> Total then
      Invalida('dados do PNG incompletos.');
  end;

  /// Desfaz o filtro de uma linha; AAnterior é a posição da linha de cima, ou -1.
  procedure DesfazerFiltro(AFiltro: Byte; AAtual, AAnterior, ATamanho: Integer);
  var
    I, Distancia, Esquerda, Cima, Diagonal, Estimativa, DE, DC, DD, Soma: Integer;
  begin
    if AFiltro > 4 then
      Invalida('filtro do PNG desconhecido.');
    if AFiltro = 0 then
      Exit;
    // Distância até o byte do pixel da esquerda.
    Distancia := (BitsPorPixel + 7) div 8;
    for I := 0 to ATamanho - 1 do
    begin
      Esquerda := 0;
      Cima := 0;
      Diagonal := 0;
      if I >= Distancia then
        Esquerda := Linhas[AAtual + I - Distancia];
      if AAnterior >= 0 then
      begin
        Cima := Linhas[AAnterior + I];
        if I >= Distancia then
          Diagonal := Linhas[AAnterior + I - Distancia];
      end;
      case AFiltro of
        1: Soma := Esquerda;
        2: Soma := Cima;
        3: Soma := (Esquerda + Cima) div 2;
      else
        // Paeth: o vizinho mais próximo da estimativa.
        Estimativa := Esquerda + Cima - Diagonal;
        DE := Abs(Estimativa - Esquerda);
        DC := Abs(Estimativa - Cima);
        DD := Abs(Estimativa - Diagonal);
        if (DE <= DC) and (DE <= DD) then
          Soma := Esquerda
        else if DC <= DD then
          Soma := Cima
        else
          Soma := Diagonal;
      end;
      Linhas[AAtual + I] := Byte((Linhas[AAtual + I] + Soma) and $FF);
    end;
  end;

  /// Amostra de número AIndice da linha, no valor original da profundidade.
  function Amostra(ALinha, AIndice: Integer): Integer;
  var
    Bit: Integer;
  begin
    case Profundidade of
      8: Result := Linhas[ALinha + AIndice];
      16: Result := (Linhas[ALinha + 2 * AIndice] shl 8) or Linhas[ALinha + 2 * AIndice + 1];
    else
      Bit := AIndice * Profundidade;
      Result := (Linhas[ALinha + Bit div 8] shr (8 - Profundidade - Bit mod 8)) and
        ((1 shl Profundidade) - 1);
    end;
  end;

  function OitoBits(AValor: Integer): Byte;
  begin
    if Profundidade = 16 then
      Result := AValor shr 8
    else if Profundidade = 8 then
      Result := AValor
    else
      Result := AValor * 255 div ((1 shl Profundidade) - 1);
  end;

  /// Valor de 16 bits do bloco de transparência.
  function CorTransparente(AIndice: Integer): Integer;
  begin
    Result := LerPalavra(Transparencia, 2 * AIndice);
  end;

  procedure ConverterLinha(ALinha, AColunas, AX, APassoX, AY: Integer);
  var
    I, Destino, Indice, V, Verde, Azul: Integer;
    R, G, B, A: Byte;
  begin
    for I := 0 to AColunas - 1 do
    begin
      A := 255;
      case TipoDeCor of
        0:
          begin
            V := Amostra(ALinha, I);
            R := OitoBits(V);
            G := R;
            B := R;
            if (Length(Transparencia) >= 2) and (V = CorTransparente(0)) then
              A := 0;
          end;
        2:
          begin
            V := Amostra(ALinha, 3 * I);
            Verde := Amostra(ALinha, 3 * I + 1);
            Azul := Amostra(ALinha, 3 * I + 2);
            R := OitoBits(V);
            G := OitoBits(Verde);
            B := OitoBits(Azul);
            if (Length(Transparencia) >= 6) and (V = CorTransparente(0)) and
              (Verde = CorTransparente(1)) and (Azul = CorTransparente(2)) then
              A := 0;
          end;
        3:
          begin
            Indice := Amostra(ALinha, I);
            if 3 * Indice + 2 >= Length(Paleta) then
              Invalida('cor fora da paleta do PNG.');
            R := Paleta[3 * Indice];
            G := Paleta[3 * Indice + 1];
            B := Paleta[3 * Indice + 2];
            if Indice < Length(Transparencia) then
              A := Transparencia[Indice];
          end;
        4:
          begin
            R := OitoBits(Amostra(ALinha, 2 * I));
            G := R;
            B := R;
            A := OitoBits(Amostra(ALinha, 2 * I + 1));
          end;
      else
        R := OitoBits(Amostra(ALinha, 4 * I));
        G := OitoBits(Amostra(ALinha, 4 * I + 1));
        B := OitoBits(Amostra(ALinha, 4 * I + 2));
        A := OitoBits(Amostra(ALinha, 4 * I + 3));
      end;
      Destino := 4 * (AY * FLargura + AX + I * APassoX);
      FPixels[Destino] := B;
      FPixels[Destino + 1] := G;
      FPixels[Destino + 2] := R;
      FPixels[Destino + 3] := A;
      if A < 255 then
        FTemTransparencia := True;
    end;
  end;

  procedure Converter;
  var
    Passagem, Colunas, Total, Y, Tamanho, Inicio, Atual, Anterior: Integer;
  begin
    SetLength(FPixels, 4 * FLargura * FAltura);
    Inicio := 0;
    for Passagem := 0 to UltimaPassagem do
    begin
      Colunas := LarguraDaPassagem(Passagem);
      Total := AlturaDaPassagem(Passagem);
      if (Colunas <= 0) or (Total <= 0) then
        Continue;
      Tamanho := BytesPorLinha(Colunas);
      Anterior := -1;
      for Y := 0 to Total - 1 do
      begin
        Atual := Inicio + 1;
        DesfazerFiltro(Linhas[Inicio], Atual, Anterior, Tamanho);
        if Entrelacado = 0 then
          ConverterLinha(Atual, Colunas, 0, 1, Y)
        else
          ConverterLinha(Atual, Colunas, InicioX[Passagem], PassoX[Passagem],
            InicioY[Passagem] + Y * PassoY[Passagem]);
        Anterior := Atual;
        Inc(Inicio, Tamanho + 1);
      end;
    end;
  end;

begin
  Profundidade := 0;
  TipoDeCor := 0;
  Entrelacado := 0;
  BitsPorPixel := 0;
  Comprimido := TMemoryStream.Create;
  try
    LerBlocos;
    ConferirFormato;
    Descomprimir;
    Converter;
  finally
    Comprimido.Free;
  end;
end;

end.
