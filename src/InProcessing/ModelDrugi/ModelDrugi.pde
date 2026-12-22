// ModelDrugi.pde — samodzielny port z ActionScript 3 (Processing 4)
// ModelDrugi („Kto ma lepsze miejsce ten lepszy”) wraz z pomocniczymi klasami 
// Slupek i RGBColor w stylu spójnym z poprzednim portem.   
// Co specyficznego przeniosłem z ModelDrugi.as
// * Unikalność po samym x — w positionFree(posX) zachowałem oryginalny warunek (sprawdza tylko x, bez y),
//   co przy 75 słupkach i ograniczonej liczbie pozycji może czasem dobić do limitu guards.
// * Indywidualne tempo wzrostu (eRy) i elipsy — każdy słupek dostaje własny mnożnik 1 + eR oraz powiązaną
//   elipsę o przezroczystości 0.75 (wygaszaną razem ze sceną w afterLastStep()), a po osiągnięciu limit
//   jego kolor zmienia się na 0xFFFF00.
// * Zachowana ciekawostka z RGBColor — jak w jedynce, toColor() przycina składowe do 0..255,
//   więc PositKolor.g = 255 - ... daje maksymalną zieleń, a r = 255 - g w praktyce wychodzi 0
//   (zawsze możesz to zmienić, jeśli wolisz płynny gradient czerwono-zielony).

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model #2 - AB";

ArrayList<Slupek> slupki = new ArrayList<Slupek>();
ArrayList<Float> eRy = new ArrayList<Float>();
ArrayList<ElipsaMiejsca> elipsy = new ArrayList<ElipsaMiejsca>();

float limit;
float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int state = 0; // 0 = symulacja, 1 = wygaszanie po zakończeniu

PGraphics bgLayer;

void settings() {
  size(iniWidth, iniHeight);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(30);
  bgLayer = createBackground(width, height);
  initialise();
}

PGraphics createBackground(int w, int h) {
  PGraphics pg = createGraphics(w, h);
  pg.beginDraw();

  // Gradient radialny w odcieniach żółtego/oliwkowego z ModelDrugi.as (0xFFFF00 -> 0x444400)
  float cx = w * 0.5;
  float cy = h * 0.5;
  float maxR = dist(0, 0, cx, cy);
  int steps = 40;
  pg.noStroke();
  for (int i = steps; i >= 1; i--) {
    float t = i / (float) steps;
    int col = lerpColor(color(0xFF, 0xFF, 0x00), color(0x44, 0x44, 0x00), 1.0 - t);
    pg.fill(col);
    float r = maxR * t * 1.4;
    pg.ellipse(cx, cy, r * 2, r * 2);
  }

  // Dolny pas sceny
  pg.fill(0x00, 0xCC, 0x00);
  pg.noStroke();
  pg.rect(0, (h / 3.0) * 2.0, w, h / 3.0);

  // Ramka scenki
  pg.noFill();
  pg.stroke(0x00, 0x99, 0xFF);
  pg.rect(0, 0, w - 1, h - 1);

  pg.endDraw();
  return pg;
}

// W ModelDrugi.as PositionFree sprawdza wyłącznie współrzędną X
boolean positionFree(int posX) {
  for (Slupek s : slupki) {
    if ((int) s.x == posX) {
      return false;
    }
  }
  return true;
}

void initialise() {
  final int N = 75;
  final int Rz = 5;
  final float begYpos = iniHeight - iniHeight / 5.0;
  final float odlegloscPionowa = (iniHeight - 10 - begYpos) / Rz;
  final float szerokoscSlupka = 9;
  final float konieczneMiejsce = szerokoscSlupka + 5;

  float miejsc = ((iniWidth - Rz * Slupek.vertDeph) / konieczneMiejsce) - 1;
  float xKrok = (iniWidth - Rz * Slupek.vertDeph) / (miejsc + 1);

  limit = begYpos - 3 * Slupek.vertDeph;
  slupki.clear();
  eRy.clear();
  elipsy.clear();

  int perRow = N / Rz;
  for (int j = 0; j < Rz; j++) {
    int posY = (int) (begYpos + j * odlegloscPionowa);
    for (int i = 0; i < perRow; i++) {
      int randPosX;
      int guards = 0;
      do {
        randPosX = (int) ((Rz - j) * Slupek.vertDeph + floor(random(miejsc)) * xKrok);
        guards++;
      } while (!positionFree(randPosX) && guards < 1000);

      // Tempo wzrostu (maks. +5% na klatkę, silnie skośne ku małym wartościom)
      float eR = random(1) * random(1) * random(1) * 0.05;

      // Kolor miejsca na bazie eR (w AS3 g jest przycinane do 255 w toColor())
      RGBColor positKolor = new RGBColor(0);
      positKolor.g = (int) (255 - (eR * 20) * 200);
      int elipsaCol = positKolor.toColor();

      float ew = xKrok;
      float eh = odlegloscPionowa;
      ElipsaMiejsca el = new ElipsaMiejsca(
        randPosX + ew / 3.0,
        posY - eh / 4.0,
        ew,
        eh,
        elipsaCol,
        0.75
      );
      elipsy.add(el);

      positKolor.r = 255 - positKolor.g;
      positKolor.b = 0;

      Slupek kolejny = new Slupek(randPosX, posY, szerokoscSlupka, 1, positKolor.toColor());
      kolejny.visible = false;
      slupki.add(kolejny);
      eRy.add(1.0 + eR);
    }
  }

  // Wybór pierwszego słupka albo start wszystkich naraz
  if (random(1) < 0.8) {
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
  image(bgLayer, 0, 0);

  if (state == 0) {
    simulationStep();
  } else {
    afterLastStep();
  }

  for (ElipsaMiejsca el : elipsy) {
    el.draw(g, fadeAlpha);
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
      if (random(1) < 0.01) {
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

// --- Elipsa oznaczająca jakość miejsca ---
static class ElipsaMiejsca {
  float x, y, w, h, alpha;
  int col;

  ElipsaMiejsca(float x, float y, float w, float h, int col, float alpha) {
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
    this.col = col;
    this.alpha = alpha;
  }

  void draw(PGraphics g, float globalAlpha) {
    float a = max(0, min(1, alpha * globalAlpha));
    int aFill = (int) (a * 255);
    int aStroke = (int) (a * 0.25 * 255);

    RGBColor c = new RGBColor(col);
    g.pushMatrix();
    g.translate(x, y);
    g.stroke(c.r, c.g, c.b, aStroke);
    g.strokeWeight(1);
    g.fill(c.r, c.g, c.b, aFill);
    g.ellipse(0, h * 0.25, w, h);
    g.popMatrix();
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