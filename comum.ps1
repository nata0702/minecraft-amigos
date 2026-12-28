$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = 'Tls12'
$Repo  = 'nata0702/minecraft-amigos'
$Mundo = 'Jogar com os amigos'
$Aqui  = $PSScriptRoot
if ($env:MC_TESTE) { $MC = $env:MC_TESTE } else { $MC = Join-Path $env:APPDATA '.minecraft' }
$Save   = Join-Path $MC "saves\$Mundo"
$Marca  = Join-Path $MC 'mundo-amigos-versao.txt'
$Prog   = Join-Path $env:USERPROFILE 'MinecraftAmigos\programa'
$env:GH_CONFIG_DIR = Join-Path $Prog 'config'
$GH = Join-Path $Prog 'gh.exe'

Add-Type -ReferencedAssemblies 'System.IO.Compression','System.IO.Compression.FileSystem' -TypeDefinition @'
using System; using System.IO; using System.IO.Compression; using System.Text;
public static class Pacote {
  static int I2(byte[] b,int p){ return (b[p]<<8)|b[p+1]; }
  static int I4(byte[] b,int p){ return (b[p]<<24)|(b[p+1]<<16)|(b[p+2]<<8)|b[p+3]; }
  static int Pula(byte[] b,int p,int t){
    switch(t){
      case 1: return p+1; case 2: return p+2; case 3: case 5: return p+4; case 4: case 6: return p+8;
      case 7: return p+4+I4(b,p); case 8: return p+2+I2(b,p);
      case 9: { int s=b[p],n=I4(b,p+1); p+=5; for(int i=0;i<n;i++) p=Pula(b,p,s); return p; }
      case 10: while(b[p]!=0){ int s=b[p]; p=Pula(b,p+3+I2(b,p+1),s); } return p+1;
      case 11: return p+4+4*I4(b,p); case 12: return p+4+8*I4(b,p);
    }
    throw new Exception("level.dat com formato inesperado");
  }
  static bool Acha(byte[] b,int p,string nome,out int ini,out int val,out int fim){
    while(b[p]!=0){ int t=b[p],n=I2(b,p+1); string s=Encoding.UTF8.GetString(b,p+3,n); int v=p+3+n,f=Pula(b,v,t);
      if(s==nome){ ini=p; val=v; fim=f; return true; } p=f; }
    ini=val=fim=0; return false;
  }
  static byte[] Abre(string arq){ using(var g=new GZipStream(File.OpenRead(arq),CompressionMode.Decompress)) using(var m=new MemoryStream()){ g.CopyTo(m); return m.ToArray(); } }
  // Tira do level.dat a copia do inventario de quem hospedou. O original fica em playerdata.
  public static byte[] SemDono(string mundo){
    byte[] b=Abre(Path.Combine(mundo,"level.dat")); int a,d,f,i,v,z,x,uv,y;
    if(!Acha(b,3+I2(b,1),"Data",out a,out d,out f)) throw new Exception("level.dat sem Data");
    if(Acha(b,d,"Player",out i,out v,out z)){
      if(!Acha(b,v,"UUID",out x,out uv,out y)) throw new Exception("jogador sem UUID");
      var h=new StringBuilder(); for(int k=0;k<16;k++) h.Append(b[uv+4+k].ToString("x2")); string u=h.ToString();
      u=u.Substring(0,8)+"-"+u.Substring(8,4)+"-"+u.Substring(12,4)+"-"+u.Substring(16,4)+"-"+u.Substring(20);
      if(!File.Exists(Path.Combine(mundo,"playerdata",u+".dat"))) throw new Exception("faltam os itens de quem hospedou em playerdata");
      var o=new byte[b.Length-(z-i)]; Buffer.BlockCopy(b,0,o,0,i); Buffer.BlockCopy(b,z,o,i,b.Length-z); b=o;
    }
    using(var m=new MemoryStream()){ using(var g=new GZipStream(m,CompressionMode.Compress,true)) g.Write(b,0,b.Length); return m.ToArray(); }
  }
  static void Poe(ZipArchive z,string nome,Stream s){ using(var e=z.CreateEntry(nome,CompressionLevel.Fastest).Open()) s.CopyTo(e,1<<20); }
  public static int Cria(string mundo,string config,string saida){
    int n=0; mundo=Path.GetFullPath(mundo); config=Path.GetFullPath(config);
    using(var z=ZipFile.Open(saida,ZipArchiveMode.Create)){
      using(var m=new MemoryStream(SemDono(mundo))) Poe(z,"mundo/level.dat",m);
      foreach(string p in Directory.GetFiles(mundo,"*",SearchOption.AllDirectories)){
        string r=p.Substring(mundo.Length+1).Replace('\\','/');
        if(r=="level.dat"||r=="session.lock"||r.EndsWith("_old")) continue;
        using(var s=File.OpenRead(p)) Poe(z,"mundo/"+r,s); n++;
      }
      foreach(string p in Directory.GetFiles(config,"*",SearchOption.AllDirectories)){
        string r=p.Substring(config.Length+1).Replace('\\','/');
        if(!r.StartsWith("dungeon_difficulty/")&&!(r.EndsWith("-server.toml")&&r.IndexOf('/')<0)) continue;
        using(var s=File.OpenRead(p)) Poe(z,"config/"+r,s); n++;
      }
    } return n+1;
  }
  public static int Extrai(string zip,string destino){
    int n=0; string raiz=Path.GetFullPath(destino)+Path.DirectorySeparatorChar;
    using(var z=ZipFile.OpenRead(zip)) foreach(var e in z.Entries){
      string p=Path.GetFullPath(Path.Combine(raiz,e.FullName)); if(!p.StartsWith(raiz,StringComparison.OrdinalIgnoreCase)) throw new Exception("zip invalido");
      Directory.CreateDirectory(Path.GetDirectoryName(p)); using(var i=e.Open()) using(var o=File.Create(p)) i.CopyTo(o,1<<20); n++; }
    return n;
  }
}
'@

function Pare($m) { Write-Host ''; Write-Host $m -ForegroundColor Red; exit 1 }

function Confere-Fechado {
  $l = Join-Path $Save 'session.lock'
  if (Test-Path $l) {
    try { $f = [IO.File]::Open($l, 'Open', 'ReadWrite', 'None'); $x = $f.ReadByte(); $f.Close() }
    catch { Pare 'O mundo está aberto. Saia do mundo e feche o Minecraft, depois tente de novo.' }
  }
}

function Prepara-GitHub {
  if (-not (Test-Path $GH)) {
    Write-Host 'Baixando o programa oficial do GitHub (15 MB)...'
    New-Item -ItemType Directory -Force $Prog | Out-Null
    $z = Join-Path $Prog 'gh.zip'; $t = Join-Path $Prog 'gh-novo'
    (New-Object Net.WebClient).DownloadFile('https://github.com/cli/cli/releases/download/v2.108.0/gh_2.108.0_windows_amd64.zip', $z)
    [void][Pacote]::Extrai($z, $t)
    $a = Get-AuthenticodeSignature "$t\bin\gh.exe"
    if ($a.Status -ne 'Valid' -or $a.SignerCertificate.Subject -notmatch 'O="GitHub, Inc\."') { Pare 'O programa baixado não tem a assinatura do GitHub. Parei por segurança.' }
    Move-Item "$t\bin\gh.exe" $GH; Remove-Item $t -Recurse; Remove-Item $z
  }
  $ErrorActionPreference = 'Continue'
  & $GH auth status 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) {
    Write-Host 'Entre na SUA conta do GitHub: copie o código que vai aparecer e aperte Enter.' -ForegroundColor Yellow
    & $GH auth login -h github.com -p https --web --skip-ssh-key
    if ($LASTEXITCODE -ne 0) { Pare 'O login não deu certo. Tente de novo.' }
  }
  & $GH repo view $Repo --json name 2>&1 | Out-Null
  if ($LASTEXITCODE -ne 0) { Pare "Sem acesso a $Repo. Aceite o convite no seu e-mail ou em github.com/$Repo/invitations e confira a internet." }
  $ErrorActionPreference = 'Stop'
}

# Versoes do mundo da mais nova para a mais antiga. O nome tem a data, entao ordena certo.
function Versoes {
  $j = & $GH api "repos/$Repo/releases?per_page=100"
  if ($LASTEXITCODE -ne 0) { Pare 'Não consegui ver as versões no GitHub.' }
  $r = ($j -join "`n") | ConvertFrom-Json
  @($r | Where-Object { $_.tag_name -like 'mundo-*' -and -not $_.draft -and $_.assets.Count -gt 0 } | Sort-Object tag_name -Descending)
}
