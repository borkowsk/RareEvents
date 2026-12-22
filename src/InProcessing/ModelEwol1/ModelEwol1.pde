// ModelEvol1.pde — samodzielny port z ActionScript 3 (Processing 4)
// ModelEvol1 („Im kolor bliższy białego tym lepszy”) — z tablicą popcount (Bits),
// mutacją bitową RGB (mozeMutuj), torusem sąsiedztwa, skalowaniem 2x oraz wygaszaniem i
// restartem po dominacji bieli, dwukliku lub klawiszu R
// Różnice i szczegóły względem ModelEvol1.as
// * Ostrość pikseli przy skali 2x — w Processing domyślny image() potrafi wygładzać bufor;
//   jeśli chcesz idealnie twarde „kwadraty” jak w Bitmap ze scaleX = 2, możesz w setup()
//   dodać ((PGraphicsOpenGL)g) nie jest potrzebne, w Java2D w draw() używa się
//   hint(DISABLE_TEXTURE_MIPMAPS) tylko dla P2D/P3D, a w domyślnym trybie wystarczy noSmooth() //   przed image(...) (choć w Java2D image() i tak bywa lekko filtrowane).
// * Logika mozeMutuj — zachowałem oryginalny warunek
//      poz > 23 na 240 * 1000 (czyli bardzo rzadka mutacja na pojedynczym bicie z 0..23),
//   bo przy częstszej mutacji populacja znacznie wolniej zbiegłaby do 0xFFFFFF.
// * Interakcja — losowanie koloru tytułu przy ruchu myszy odpowiada onMouseOverMy,
//   dwuklik wymusza przejście do wygaszania, a R resetuje od razu.

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model ewolucji #1";

PImage obszar; // bufor (iniWidth/2 x iniHeight/2), rysowany w skali 2x
int[] bits;

float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int titleColor = 0xFF000000;
int state = 0; // 0 = symulacja, 1 = wygaszanie po zakończeniu
int stopRequest = 0;

final int[][] moves = {
  { 1,  1}, { 0,  1}, {-1,  1},
  { 1, -1}, { 0, -1}, {-1, -1},
  {-1,  0}, { 1,  0}, { 0,  0}
};

void settings() {
  size(iniWidth, iniHeight);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(999);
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
  int w = max(1, iniWidth / 2);
  int h = max(1, iniHeight / 2);
  obszar = createImage(w, h, ARGB);

  obszar.loadPixels();
  for (int i = 0; i < obszar.pixels.length; i++) {
    obszar.pixels[i] = 0x00000000;
  }
  int cx = w / 2;
  int cy = h / 2;
  obszar.pixels[cy * w + cx] = 0xFF000001; // pojedynczy „zarodek”
  obszar.updatePixels();

  titleAlpha = 1.0;
  fadeAlpha = 1.0;
  titleColor = color((int) random(256), (int) random(256), (int) random(256));
  stopRequest = 0;
  state = 0;
}

int mozeMutuj(int parent) {
  int gens = parent;
  int poz = (int) random(240 * 1000);
  if (poz > 23) {
    return gens;
  }
  int mask = 1 << poz; // chroni kanał alpha (bity 24..31)
  gens ^= mask;
  return gens;
}

int lepsze(int f, int s) {
  int rF = (f >>> 16) & 0xFF;
  int gF = (f >>> 8) & 0xFF;
  int bF = f & 0xFF;

  int rS = (s >>> 16) & 0xFF;
  int gS = (s >>> 8) & 0xFF;
  int bS = s & 0xFF;

  int ileWF = bits[rF] + bits[gF] + bits[bF];
  int ileWS = bits[rS] + bits[gS] + bits[bS];
  return ileWF - ileWS;
}

void simulationStep() {
  titleAlpha *= 0.95;

  int w = obszar.width;
  int h = obszar.height;
  int fullSize = w * h;
  int mc = fullSize / 10;
  int ileBialych = 0;

  obszar.loadPixels();
  int[] px = obszar.pixels;

  for (int i = 0; i < mc; i++) {
    int pos = (int) random(fullSize);
    int x = pos % w;
    int y = pos / w;

    int dir = (int) random(8); // 0..7 jak w AS3 (Math.random() * 7.99999)
    int vx = moves[dir][0];
    int vy = moves[dir][1];
    int nx = (w + x + vx) % w;
    int ny = (h + y + vy) % h;

    int idx1 = y * w + x;
    int idx2 = ny * w + nx;

    int first = px[idx1];
    int second = px[idx2];

    int firstA = first & 0xFF000000;
    int secondA = second & 0xFF000000;

    if (firstA != 0 && (first & 0x00FFFFFF) == 0x00FFFFFF) {
      ileBialych++;
    }

    if (firstA == 0 && secondA == 0) {
      continue;
    } else if (firstA != 0 && secondA == 0) {
      px[idx2] = first;
      if (random(1) < 0.75) {
        px[idx1] = mozeMutuj(first);
      } else {
        px[idx1] = second;
      }
    } else if (firstA == 0 && secondA != 0) {
      px[idx1] = second;
      if (random(1) < 0.75) {
        px[idx2] = mozeMutuj(second);
      } else {
        px[idx2] = first;
      }
    } else {
      if (first == second) {
        px[idx2] = mozeMutuj(second);
      } else {
        int fvS = lepsze(first, second);
        if (fvS > 0) {
          px[idx2] = 0x00000000;
        } else if (fvS < 0) {
          px[idx1] = 0x00000000;
        }
      }
    }
  }

  obszar.updatePixels();

  if (ileBialych > mc * 0.75 || stopRequest > 0) {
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

  // Rysowanie bufora w skali 2x (bez rozmywania interpolacją, bliżej pikseli z BitmapData)
  pushMatrix();
  scale(2.0);
  tint(255, max(0, min(1, fadeAlpha)) * 255);
  image(obszar, 0, 0);
  noTint();
  popMatrix();

  // Ramka scenki
  noFill();
  stroke(0x00, 0x99, 0xFF);
  rect(0, 0, width - 1, height - 1);

  drawTitle();
}

void drawTitle() {
  float a = titleAlpha;
  if (mouseX >= 0 && mouseX < width && mouseY >= 0 && mouseY < height && state == 0) {
    a = max(a, 0.75);
  }
  if (a > 0.01) {
    int r = (titleColor >>> 16) & 0xFF;
    int g = (titleColor >>> 8) & 0xFF;
    int b = titleColor & 0xFF;
    fill(r, g, b, a * 255);
    textSize(14);
    textAlign(LEFT, TOP);
    text(modelTitle, 6, 4);
  }
}

void mouseMoved() {
  if (state == 0) {
    titleColor = color((int) random(256), (int) random(256), (int) random(256));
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