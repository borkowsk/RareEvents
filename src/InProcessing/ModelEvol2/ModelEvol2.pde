// ModelEvol2.pde — samodzielny port z ActionScript 3 (Processing 4)
// ModelEvol2 („Model ewolucji #2”) od razu z tym samym szybkim wzorcem,
// który sprawdził się w ModelEvol1 — osobne tablice danych
// (daneAutot, daneHetero, srodowiskoAlpha), SplittableRandom,
// kopiowanie do PImage dopiero po zakończeniu kroku symulacji oraz nakładane warstwy w P2D.
// Co tu jest istotne przy portingowaniu ModelEvol2
//
// * Trzy warstwy o różnej skali — światło (autotW × autotH skalowane 2x),
//   autotrofy (autotW × autotH skalowane 2x) oraz
//   heterotrofy (heteroW × heteroH w skali 1:1) są odtworzone tak,
//   by zjadanie pod nogami działało w proporcji 2:1
//
// * Dane poza teksturą — daneAutot i daneHetero trzymają pełne wartości ARGB bez ryzyka,
//   że premultiplied alpha w buforze graficznym zamuli lub zniekształci niskie bity,
//   a syncImages() aktualizuje PImage dopiero na koniec kroku.
//
// * Uwaga na wydajność przy 1024×600 — warstwa heterotrofów ma pełny rozmiar ekranu
//   (mcH = fullSizeH / 10 to ok. 61 tys. losowań na klatkę), więc jeśli na słabszym
//   GPU w P2D będzie spadać płynność, najprościej zmniejszyć frameRate
//   albo przeliczać mcH np. przez / 20

import java.util.SplittableRandom;

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model ewolucji #2";

int autotW, autotH;
int heteroW, heteroH;

int[] srodowiskoAlpha; // kanał alfa światła (0..255) dla warstwy autotrofów
int[] daneAutot;       // prawdziwe dane autotrofów (ARGB)
int[] daneHetero;      // prawdziwe dane heterotrofów (ARGB)

PImage imgSrodowisko;
PImage imgAutot;
PImage imgHetero;

int[] bits;
SplittableRandom rng = new SplittableRandom();

float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int titleColor = 0xFFFFFFFF;
int state = 0; // 0 = symulacja, 1 = wygaszanie
int stopRequest = 0;

final int[] moveX = { 1,  0, -1,  1,  0, -1, -1,  1, 0};
final int[] moveY = { 1,  1,  1, -1, -1, -1,  0,  0, 0};

void settings() {
  size(iniWidth, iniHeight, P2D);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(160);
  noSmooth();
  bits = fillBitNumber();
  initialise();
}

int[] fillBitNumber() {
  int[] tbl = new int[256];
  for (int i = 0; i < 256; i++) {
    int b = i;
    int licz = 0;
    for (int j = 0; j < 8; j++) {
      if ((b & 0x1) != 0) licz++;
      b >>>= 1;
    }
    tbl[i] = licz;
  }
  return tbl;
}

void initialise() {
  autotW = max(1, iniWidth / 2);
  autotH = max(1, iniHeight / 2);
  heteroW = max(1, iniWidth);
  heteroH = max(1, iniHeight);

  srodowiskoAlpha = new int[autotW * autotH];
  daneAutot = new int[autotW * autotH];
  daneHetero = new int[heteroW * heteroH];

  imgSrodowisko = createImage(autotW, autotH, ARGB);
  imgAutot = createImage(autotW, autotH, ARGB);
  imgHetero = createImage(heteroW, heteroH, ARGB);

  // Gradient światła (żółtawy jak 0x00AAAA00 z rosnącą alfą w dół)
  imgSrodowisko.loadPixels();
  for (int y = 0; y < autotH; y++) {
    int a = (int) (255.0 * (y / (float) autotH));
    int col = (a << 24) | 0x00AAAA00;
    int rowOffset = y * autotW;
    for (int x = 0; x < autotW; x++) {
      int idx = rowOffset + x;
      srodowiskoAlpha[idx] = a;
      imgSrodowisko.pixels[idx] = col;
    }
  }
  imgSrodowisko.updatePixels();

  // Zarodek autotrofa
  int posy = autotH / 2;
  int posx = posy;
  int pos = posx + posy * autotW;
  daneAutot[pos] = 0x5508FFFF;
  println("!!![ " + posx + "," + posy + "]=" + pos);

  // Zarodek heterotrofa
  posy = heteroH / 2 + 2;
  posx = posy;
  pos = posx + posy * heteroW;
  daneHetero[pos] = 0x77AA08FF;
  println("???[ " + posx + "," + posy + "]=" + pos);

  syncImages();

  titleAlpha = 1.0;
  fadeAlpha = 1.0;
  titleColor = color(rng.nextInt(256), rng.nextInt(256), rng.nextInt(256));
  stopRequest = 0;
  state = 0;
}

void syncImages() {
  imgAutot.loadPixels();
  System.arraycopy(daneAutot, 0, imgAutot.pixels, 0, daneAutot.length);
  imgAutot.updatePixels();

  imgHetero.loadPixels();
  System.arraycopy(daneHetero, 0, imgHetero.pixels, 0, daneHetero.length);
  imgHetero.updatePixels();
}

int liczKosztPotomka(int genyPot) {
  int b = genyPot & 0xFF;
  int g = (genyPot >>> 8) & 0xFF;
  int r = (genyPot >>> 16) & 0xFF;

  int pom = 8 - bits[b];
  if (pom == 8) pom = 512;
  else pom *= pom;

  pom += (bits[g] * bits[g]) / 2;
  return pom + bits[r];
}

int mozeMutuj(int parent) {
  int poz = rng.nextInt(240 * 10);
  if (poz > 23) return parent;
  return parent ^ (1 << poz);
}

int mozeMutujHetero(int parent) {
  int poz = rng.nextInt(240 * 5);
  if (poz > 23) return parent;
  return parent ^ (1 << poz);
}

int fotosynteza(int en, int ch, int lht) {
  if (en > 255) return 255;
  double pom = (255.0 - Math.abs((255 - ch) - lht)) / 255.0;
  pom = en * (1.0 + pom);
  if (pom > 255.0) return 255;
  return (int) pom;
}

int packARGB(int a, int r, int g, int b) {
  a = max(0, min(255, a));
  r = max(0, min(255, r));
  g = max(0, min(255, g));
  b = max(0, min(255, b));
  return (a << 24) | (r << 16) | (g << 8) | b;
}

void simulationStep() {
  titleAlpha *= 0.95;

  // --- 1. Warstwa autotrofów ---
  int fullSizeA = autotW * autotH;
  int mcA = fullSizeA / 10;

  for (int i = 0; i < mcA; i++) {
    int opos = rng.nextInt(fullSizeA);
    int ox = opos % autotW;
    int oy = opos / autotW;

    int dir = rng.nextInt(8);
    int nx = (autotW + ox + moveX[dir]) % autotW;
    int ny = oy + moveY[dir];
    if (ny < 0) {
      ny = 0;
      if (oy == 0 && nx == ny) ny = oy + 1;
    } else if (ny >= autotH) {
      ny = autotH - 1;
      if (ny == oy && nx == ny) ny = oy - 1;
    }
    int npos = nx + ny * autotW;

    int first = daneAutot[opos];
    int second = daneAutot[npos];

    int fa = (first >>> 24) & 0xFF;
    int sa = (second >>> 24) & 0xFF;

    if (fa == 0 && sa == 0) continue;

    int lightF = srodowiskoAlpha[opos];
    int lightS = srodowiskoAlpha[npos];

    int fr = (first >>> 16) & 0xFF;
    int fg = (first >>> 8) & 0xFF;
    int fb = first & 0xFF;

    int sr = (second >>> 16) & 0xFF;
    int sg = (second >>> 8) & 0xFF;
    int sb = second & 0xFF;

    if (fa != 0 && sa == 0) {
      fa = fotosynteza(fa, fg, lightF);
      int firstPacked = packARGB(fa, fr, fg, fb);
      int pot = mozeMutuj(firstPacked);
      int uposazenie = (fr & 0x3F) + 2;
      int potA = uposazenie;
      pot = (pot & 0x00FFFFFF) | ((potA & 0xFF) << 24);
      uposazenie += liczKosztPotomka(pot);

      if (uposazenie < fa) {
        daneAutot[npos] = pot;
        fa -= uposazenie;
      }
      fa -= 1;
      daneAutot[opos] = packARGB(fa, fr, fg, fb);
    } else if (fa == 0 && sa != 0) {
      sa = fotosynteza(sa, sg, lightS);
      int secondPacked = packARGB(sa, sr, sg, sb);
      int pot = mozeMutuj(secondPacked);
      int uposazenie = (sr & 0x3F) + 2; // poprawka błędu z oryginału (z firstRGB.r)
      int potA = uposazenie;
      pot = (pot & 0x00FFFFFF) | ((potA & 0xFF) << 24);
      uposazenie += liczKosztPotomka(pot);

      if (uposazenie < sa) {
        daneAutot[opos] = pot;
        sa -= uposazenie;
      }
      sa -= 1;
      daneAutot[npos] = packARGB(sa, sr, sg, sb);
    } else {
      fa = fotosynteza(fa, fg, lightF);
      sa = fotosynteza(sa, sg, lightS);

      if (fa == sa || fa < 245 || sa < 245) {
        double rDist = 5.0 + rng.nextDouble() * rng.nextDouble() * rng.nextDouble() * rng.nextDouble() * (autotH / 2.0);
        double k = rng.nextDouble() * 2.0 * Math.PI;

        int mx = (int) ((autotW + ox + rDist * Math.sin(k)) % autotW);
        int my = (int) (oy + rDist * Math.cos(k));
        if (my < 0) my = 0;
        else if (my >= autotH) my = autotH - 1;
        int mpos = mx + my * autotW;

        int firstPacked = packARGB(fa, fr, fg, fb);
        int pot = mozeMutuj(firstPacked);
        int uposazenie = (fr & 0x3F) + 2;
        int potA = uposazenie;
        pot = (pot & 0x00FFFFFF) | ((potA & 0xFF) << 24);
        uposazenie += liczKosztPotomka(pot);

        if (uposazenie < fa) {
          daneAutot[mpos] = pot;
          fa -= uposazenie;
        }
      } else {
        if (fa > sa) {
          fa = (int) (fa * 0.95);
          sa = (int) (sa * 0.75);
        } else {
          fa = (int) (fa * 0.75);
          sa = (int) (sa * 0.95);
        }
      }

      fa = (int) (fa * 0.997);
      sa = (int) (sa * 0.997);

      daneAutot[opos] = packARGB(fa, fr, fg, fb);
      daneAutot[npos] = packARGB(sa, sr, sg, sb);
    }
  }

  // --- 2. Warstwa heterotrofów ---
  int fullSizeH = heteroW * heteroH;
  int mcH = fullSizeH / 10;

  for (int i = 0; i < mcH; i++) {
    int opos = rng.nextInt(fullSizeH);
    int ox = opos % heteroW;
    int oy = opos / heteroW;

    int first = daneHetero[opos];
    int fa = (first >>> 24) & 0xFF;
    if (fa == 0) continue;

    int fr = (first >>> 16) & 0xFF;
    int fg = (first >>> 8) & 0xFF;
    int fb = first & 0xFF;

    double zjadl = 0.0;

    // Zjadanie autotrofa pod spodem (skala 2:1)
    int ax = ox / 2;
    int ay = oy / 2;
    int apos = ax + ay * autotW;
    int prey = daneAutot[apos];
    int pa = (prey >>> 24) & 0xFF;

    if (pa != 0) {
      int pr = (prey >>> 16) & 0xFF;
      int pg = (prey >>> 8) & 0xFF;
      int pb = prey & 0xFF;

      int mask = fr & pb;
      if (mask != 0 && fr != 0 && pb != 0) {
        double eksp = (mask / (double) fr) * (mask / (double) pb);
        eksp *= pa;
        zjadl += eksp;
        fa = (int) min(255, (int)(fa + eksp));
        pa = (int) max(0, (int)(pa - eksp / 4.0));
        daneAutot[apos] = packARGB(pa, pr, pg, pb);
      }
    }

    // Ruch / polowanie w warstwie heterotrofów
    int dir = rng.nextInt(8);
    int nx = (heteroW + ox + moveX[dir]) % heteroW;
    int ny = oy + moveY[dir];
    if (ny < 0) {
      ny = 0;
      if (oy == 0 && nx == ny) ny = oy + 1;
    } else if (ny >= heteroH) {
      ny = heteroH - 1;
      if (ny == oy && nx == ny) ny = oy - 1;
    }
    int npos = nx + ny * heteroW;
    int second = daneHetero[npos];
    int sa = (second >>> 24) & 0xFF;

    if (sa != 0) {
      int sr = (second >>> 16) & 0xFF;
      int sg = (second >>> 8) & 0xFF;
      int sb = second & 0xFF;

      int mask = fr & sb;
      if (mask != 0 && fr != 0 && sb != 0) {
        double eksp = (mask / (double) fr) * (mask / (double) sb);
        eksp *= sa * 2.0;
        zjadl += eksp;
        fa = (int) min(255, (int)(fa + eksp));

        int firstPacked = packARGB(fa, fr, fg, fb);
        daneHetero[npos] = firstPacked;
        daneHetero[opos] = 0;

        // Zamiana pozycji jak w oryginale
        int tmpPos = opos; opos = npos; npos = tmpPos;
        int tmpX = ox; ox = nx; nx = tmpX;
        int tmpY = oy; oy = ny; ny = tmpY;
        second = 0;
        sa = 0;
      }
    }

    if (sa == 0) {
      if (zjadl > (1.0 + fg * rng.nextDouble())) {
        fa = (int) (fa * 0.997);
        int firstPacked = packARGB(fa, fr, fg, fb);
        int uposazenie = liczKosztPotomka(firstPacked);
        if (uposazenie + fa * 0.1 < fa) {
          int pot = mozeMutujHetero(firstPacked);
          int potA = (int) (fa * 0.1);
          pot = (pot & 0x00FFFFFF) | ((potA & 0xFF) << 24);
          fa -= potA;
          fa -= uposazenie;
          daneHetero[npos] = pot;
        }
        daneHetero[opos] = packARGB(fa, fr, fg, fb);
      } else {
        daneHetero[opos] = 0;
        fa = (int) (fa * 0.997);
        daneHetero[npos] = packARGB(fa, fr, fg, fb);
      }
    } else {
      if (rng.nextDouble() < 0.005) fa = 0;
      else fa = (int) (fa * 0.995);
      daneHetero[opos] = packARGB(fa, fr, fg, fb);
    }
  }

  syncImages();

  if (stopRequest > 1) {
    println(modelTitle + " successed");
    state = 1;
  }
}

void afterLastStep() {
  fadeAlpha -= 0.02;
  titleAlpha = max(0, fadeAlpha);
  if (fadeAlpha <= 0) {
    initialise();
  }
}

void draw() {
  background(0);

  if (state == 0) {
    simulationStep();
  } else {
    afterLastStep();
  }

  // Warstwa 1: gradient światła (2x)
  image(imgSrodowisko, 0, 0, width, height);

  // Warstwa 2: autotrofy (2x)
  image(imgAutot, 0, 0, width, height);

  // Warstwa 3: heterotrofy (1:1)
  image(imgHetero, 0, 0, width, height);

  if (fadeAlpha < 0.999) {
    noStroke();
    fill(0, (1.0 - max(0, fadeAlpha)) * 255);
    rect(0, 0, width, height);
  }

  drawTitle();
}

void drawTitle() {
  float a = titleAlpha;
  if (mouseX >= 0 && mouseX < width && mouseY >= 0 && mouseY < height && state == 0) {
    a = max(a, 0.75);
  }
  if (a > 0.01) {
    fill((titleColor >>> 16) & 0xFF, (titleColor >>> 8) & 0xFF, titleColor & 0xFF, a * 255);
    textSize(14);
    textAlign(LEFT, TOP);
    text(modelTitle, 6, 4);
  }
}

void mouseMoved() {
  if (state == 0) {
    titleColor = color(rng.nextInt(256), rng.nextInt(256), rng.nextInt(256));
  }
}

void mouseClicked() {
  if (mouseEvent != null && mouseEvent.getClickCount() == 2 && state == 0) {
    stopRequest++;
    println("Stop requested on '" + modelTitle + "'");
  }
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    initialise();
  }
}