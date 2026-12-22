// ModelTrzeci.pde — samodzielny port z ActionScript 3 (Processing 4)
// ModelTrzeci („Lepiej mieć najlepsze miejsce (Abcd)”) wraz z 
// FillBackground(), MeanBackground(), funkcjami matematycznymi (cub, trans, bessel1) 
// oraz pomocniczymi klasami Slupek i RGBColor.
// Najważniejsze uwagi do ModelTrzeci.as
// * Bitmapa pola (Obszar) — zastąpiona przez PImage (iniWidth x iniHeight/2),
//   wypełniana bezpośrednio w pixels[] bez alokowania obiektu RGBColor na każdy piksel
//   (w oryginale w FillBackground() była to najcięższa pętla).
// * Bezpieczny meanBackground — dodałem sprawdzenie granic obszar.width / obszar.height,
//   żeby przy skrajnych wartościach posX nie wyskoczyć poza tablicę pikseli.
// * Zachowana logika eRy — mnożnik wzrostu nadal zależy od średniego RGB pod słupkiem (b, g, r),
//   a w afterLastStep() scenka wygasa przez fadeAlpha i restartuje się w initialise().

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model #3 Abdcd";

ArrayList<Slupek> slupki = new ArrayList<Slupek>();
ArrayList<Float> eRy = new ArrayList<Float>();

float limit;
float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int state = 0; // 0 = symulacja, 1 = wygaszanie po zakończeniu

PImage obszar; // odpowiednik Obszar:BitmapData (iniWidth x iniHeight/2)
int obszarY;   // odpowiednik Wyswietlacz.y (iniHeight/2)

int[][] wspolczynniki = {
  {5, 11, 23}, {7, 13, 19}, {7, 11, 19}, {7, 13, 19}, {11, 17, 19}, {11, 17, 23},
  {3, 5, 7}, {5, 7, 11}, {7, 11, 13}, {11, 13, 17},
  {3, 7, 11}, {5, 11, 13}, {7, 13, 17}, {11, 17, 19},
  {3, 7, 13}, {5, 11, 17}, {7, 13, 19}, {11, 17, 23}
};

void settings() {
  size(iniWidth, iniHeight);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(30);
  initialise();
}

float cub(float x) {
  return x * x * x;
}

float trans(float x) {
  return x * x * x * x * x;
}

float transSqrt(float x) {
  if (x > 0) return pow(x, 1.0 / 3.0);
  else if (x < 0) return -pow(-x, 1.0 / 3.0);
  else return 0;
}

float bessel1(float x) {
  if (x != 0) return sin(x) / x;
  else return 1;
}

void fillBackground() {
  int wspi = (int) random(6); // jak w AS3: Math.random() * 6
  float timeOffset = random(1);
  println(wspi + ": " + wspolczynniki[wspi][0] + "," + wspolczynniki[wspi][1] + "," + wspolczynniki[wspi][2] + " off:" + timeOffset);

  obszar.loadPixels();
  int w = obszar.width;
  int h = obszar.height;

  for (int i = 0; i < h; i++) {
    float y = i / (float) h;
    for (int j = 0; j < w; j++) {
      float x = j / (float) w;

      RGBColor pom = new RGBColor(0);
      pom.a = 255;
      pom.g = (int) (128 + 127 * bessel1((x - y) * PI * wspolczynniki[wspi][0] + timeOffset * 2 * PI));
      pom.b = (int) (128 + 127 * cub(sin(y * -x * PI * wspolczynniki[wspi][1])));
      pom.r = (int) (128 + 127 * trans(sin(-y * x * PI * wspolczynniki[wspi][2])));

      obszar.pixels[i * w + j] = pom.toColor();
    }
  }
  obszar.updatePixels();
}

void meanBackground(int x, int y, int lx, RGBColor meanColor) {
  meanColor.toRGB(0);
  int w = obszar.width;
  int h = obszar.height;

  int sumR = 0, sumG = 0, sumB = 0;
  int count = 0;

  for (int i = 0; i < lx; i++) {
    int px = x + i;
    if (px >= 0 && px < w && y >= 0 && y < h) {
      int pix = obszar.pixels[y * w + px];
      RGBColor pom = new RGBColor(pix);
      sumR += pom.r;
      sumG += pom.g;
      sumB += pom.b;
      count++;
    }
  }

  if (count > 0) {
    meanColor.r = sumR / count;
    meanColor.g = sumG / count;
    meanColor.b = sumB / count;
  }
}

void initialise() {
  int obsW = iniWidth;
  int obsH = iniHeight / 2;
  obszar = createImage(obsW, obsH, ARGB);
  obszarY = iniHeight / 2;
  fillBackground();

  final int Rz = 10;
  final float begYpos = iniHeight - iniHeight / 2.5;
  final float odlegloscPionowa = (iniHeight - 10 - begYpos) / Rz;
  final float szerokoscSlupka = 9;
  final float konieczneMiejsce = szerokoscSlupka + 5;

  float miejsc = ((iniWidth - Rz * Slupek.vertDeph) / konieczneMiejsce) - 1;
  float xKrok = (iniWidth - Rz * Slupek.vertDeph) / (miejsc + 1);
  println(Rz + "x" + miejsc);

  slupki.clear();
  eRy.clear();

  limit = begYpos - 3 * Slupek.vertDeph;

  for (int j = 0; j < Rz; j++) {
    int posY = (int) (begYpos + j * odlegloscPionowa);
    for (int i = 0; i < miejsc; i++) {
      int posX = (int) ((Rz - j) * Slupek.vertDeph + i * xKrok);

      RGBColor positKolor = new RGBColor(0);
      meanBackground(posX, posY - obszarY, (int) szerokoscSlupka, positKolor);

      Slupek kolejny = new Slupek(posX, posY, szerokoscSlupka, 1, positKolor.toColor());
      kolejny.visible = false;
      slupki.add(kolejny);

      float eR = (positKolor.b / 255.0) * 0.25 * (positKolor.g / 255.0) * 0.35 * (positKolor.r / 255.0) * 0.25;
      eRy.add(1.0 + eR);
    }
  }

  if (random(1) < 0.8 && slupki.size() > 0) {
    int losowyIndeks = (int) random(slupki.size());
    slupki.get(losowyIndeks).visible = true;
  } else {
    for (Slupek s : slupki) {
      s.visible = true;
    }
  }

  titleAlpha = 1.0;
  fadeAlpha = 1.0;
  state = 0;
}

void draw() {
  background(0);

  // Tło scenki (przybliżenie Scenka.as)
  noStroke();
  fill(0x77, 0x77, 0xCC);
  rect(0, 0, width, height);

  // Bitmapa tła/pola w dolnej połowie sceny
  tint(255, 255);
  image(obszar, 0, obszarY);

  // Ramka scenki
  noFill();
  stroke(0x00, 0x99, 0xFF);
  rect(0, 0, width - 1, height - 1);

  if (state == 0) {
    simulationStep();
  } else {
    afterLastStep();
  }

  for (Slupek s : slupki) {
    if (s.visible) {
      s.alpha = fadeAlpha;
      s.draw(g);
    }
  }

  drawTitle();
}

void simulationStep() {
  boolean bedzieKoniec = false;
  titleAlpha *= 0.95;

  for (int i = 0; i < slupki.size(); i++) {
    Slupek s = slupki.get(i);
    if (s.visible) {
      s.setBarHeight(s.getBarHeight() * eRy.get(i));
      if (s.getBarHeight() >= limit) {
        bedzieKoniec = true;
        s.setBarColor(0xFFFF00);
      }
    } else {
      if (random(1) < 0.003333) {
        s.visible = true;
      }
    }
  }

  if (bedzieKoniec) {
    state = 1;
  }
}

void afterLastStep() {
  fadeAlpha -= 0.05;
  titleAlpha = max(0, fadeAlpha);
  if (fadeAlpha <= 0) {
    initialise();
  }
}

void drawTitle() {
  float a = titleAlpha;
  if (mouseX >= 0 && mouseX < width && mouseY >= 0 && mouseY < height && state == 0) {
    a = max(a, 0.75);
  }
  if (a > 0.01) {
    fill(0, a * 255);
    textSize(14);
    textAlign(LEFT, TOP);
    text(modelTitle, 6, 4);
  }
}

void keyPressed() {
  if (key == 'r' || key == 'R') {
    initialise();
  }
}

// --- Port WBor.RGBColor ---
static class RGBColor {
  int a, r, g, b;

  RGBColor(int col) {
    toRGB(col);
  }

  void toRGB(int col) {
    a = (col >> 24) & 0xFF;
    r = (col >> 16) & 0xFF;
    g = (col >> 8) & 0xFF;
    b = col & 0xFF;
  }

  int toColor() {
    int rr = min(max(r, 0), 255);
    int gg = min(max(g, 0), 255);
    int bb = min(max(b, 0), 255);
    return (0xFF << 24) | (rr << 16) | (gg << 8) | bb;
  }
}

// --- Port WBor.Slupek ---
static class Slupek {
  static float vertDeph = 4;
  static float horiDeph = 3;

  float x, y;
  private float barWidth;
  private float barHeight;
  private int barColor;
  boolean visible = true;
  float alpha = 1.0;

  Slupek(float x, float y, float w, float h, int col) {
    this.x = x;
    this.y = y;
    this.barWidth = w;
    this.barHeight = h;
    this.barColor = col;
  }

  float getBarHeight() { return barHeight; }
  void setBarHeight(float h) { barHeight = h; }
  void setBarColor(int c) { barColor = c; }

  void draw(PGraphics g) {
    float af = max(0, min(1, alpha));
    int aByte = (int) (af * 255);

    RGBColor base = new RGBColor(barColor);
    int frontCol = (aByte << 24) | (base.r << 16) | (base.g << 8) | base.b;

    RGBColor side = new RGBColor(0);
    side.r = base.r / 2;
    side.g = base.g / 2;
    side.b = base.b / 2;
    int sideCol = (aByte << 24) | (side.r << 16) | (side.g << 8) | side.b;

    RGBColor top = new RGBColor(0);
    top.r = min(255, side.r * 3);
    top.g = min(255, side.g * 3);
    top.b = min(255, side.b * 3);
    int topCol = (aByte << 24) | (top.r << 16) | (top.g << 8) | top.b;

    g.pushMatrix();
    g.translate(x, y);

    // Front
    g.noStroke();
    g.fill(frontCol);
    g.rect(0, -barHeight, barWidth, barHeight);

    // Prawa ścianka (3D)
    g.fill(sideCol);
    g.beginShape();
    g.vertex(barWidth, -barHeight);
    g.vertex(barWidth + horiDeph, -barHeight - vertDeph);
    g.vertex(barWidth + horiDeph, -vertDeph);
    g.vertex(barWidth, 0);
    g.endShape(CLOSE);

    // Górna ścianka (3D)
    g.stroke(aByte, 255);
    g.strokeWeight(0.5);
    g.fill(topCol);
    g.beginShape();
    g.vertex(0, -barHeight);
    g.vertex(horiDeph, -barHeight - vertDeph);
    g.vertex(horiDeph + barWidth, -barHeight - vertDeph);
    g.vertex(barWidth, -barHeight);
    g.endShape(CLOSE);

    g.popMatrix();
  }
}