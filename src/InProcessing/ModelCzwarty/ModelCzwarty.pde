// ModelCzwarty.pde — samodzielny port z ActionScript 3 (Processing 4)
// ModelCzwarty („W zmiennym środowisku”) wraz z dynamicznym tłem
// (fillBackground z parametrami timeOffset, modul, rest), odświeżaniem kolorów
// i tempa wzrostu słupków w każdym kroku, „śmiercią” słupków poniżej 0.5,
// limitem 1800 kroków oraz restartem na dwuklik lub klawisz R.
// Co specyficznego przeniosłem z ModelCzwarty.as
// * Przyrostowe odświeżanie tła — fillBackground(timeOffset, 10, stepCounter % 10) aktualizuje co
//   dziesiątą linię w kroku, więc pełny cykl zmiany środowiska przebiega stopniowo jak w oryginale
// * Koszty stałe i „śmierć” słupków — mnożnik ma odjęte 0.005, słupki są ucinane do limit, a
//   spadające poniżej 0.5 znikają (visible = false)
// * Zatrzymanie i wygaszanie — po 1800 krokach lub dwukliku myszą szkic przechodzi w afterLastStep(),
//   wygasza bitmapę i słupki, po czym odpala initialise()

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model #4 W zmiennym środowisku";

ArrayList<Slupek> slupki = new ArrayList<Slupek>();

float limit;
float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int state = 0; // 0 = symulacja, 1 = wygaszanie po zakończeniu

int stepCounter = 0;
int stopRequest = 0;
int wspi;

PImage obszar; // odpowiednik Obszar:BitmapData (iniWidth x iniHeight/2)
int obszarY;   // odpowiednik Wyswietlacz.y (iniHeight/2)

int[][] wspolczynniki = {
  {3, 5, 11}, {3, 7, 11}, {5, 7, 13}, {5, 11, 23}, {7, 13, 17}, {7, 13, 19},
  {11, 17, 23},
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
  wspi = (int) random(6);
  initialise();
}

float cub(float x) {
  return x * x * x;
}

float trans(float x) {
  return x * x * x * x * x;
}

void fillBackground(float timeOffset, int modul, int rest) {
  obszar.loadPixels();
  int w = obszar.width;
  int h = obszar.height;

  int c0 = wspolczynniki[wspi][0];
  int c1 = wspolczynniki[wspi][1];
  int c2 = wspolczynniki[wspi][2];

  for (int i = 0; i < h; i++) {
    if (i % modul == rest) {
      float y = i / (float) h;
      for (int j = 0; j < w; j++) {
        float x = j / (float) w;

        RGBColor pom = new RGBColor(0);
        pom.a = 255;

        float gWave = (2.0 / 3.0) * sin((x - y) * PI * c0 + timeOffset * 2 * PI)
                    + (1.0 / 3.0) * sin((x - y) * PI * c0 * 19.0 / 7.0 + timeOffset * 2 * PI);
        pom.g = (int) (128 + 127 * gWave);
        pom.b = (int) (128 + 127 * cub(sin(y * -x * PI * c1 + timeOffset * 4 * PI)));
        pom.r = (int) (128 + 127 * trans(sin(x * -y * PI * c2 - timeOffset * 2 * PI)));

        obszar.pixels[i * w + j] = pom.toColor();
      }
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

  fillBackground(0, 1, 0);
  stepCounter = 0;
  stopRequest = 0;

  final int Rz = 10;
  final float begYpos = iniHeight - iniHeight / 2.5;
  final float odlegloscPionowa = (iniHeight - 10 - begYpos) / Rz;
  final float szerokoscSlupka = 9;
  final float konieczneMiejsce = szerokoscSlupka + 5;

  float miejsc = ((iniWidth - Rz * Slupek.vertDeph) / konieczneMiejsce) - 1;
  float xKrok = (iniWidth - Rz * Slupek.vertDeph) / (miejsc + 1);
  println(Rz + "x" + miejsc);

  slupki.clear();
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
    }
  }

  if (slupki.size() > 0) {
    int losowyIndeks = (int) random(slupki.size());
    slupki.get(losowyIndeks).visible = true;
  }

  titleAlpha = 1.0;
  fadeAlpha = 1.0;
  state = 0;
}

void draw() {
  // Tło scenki (przybliżenie Scenka.as)
  noStroke();
  fill(0x77, 0x77, 0xCC);
  rect(0, 0, width, height);

  // Dynamiczna bitmapa środowiska w dolnej połowie sceny
  tint(255, fadeAlpha * 255);
  image(obszar, 0, obszarY);
  noTint();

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
  stepCounter++;
  fillBackground(stepCounter / (600.0 * 2.0), 10, stepCounter % 10);

  titleAlpha *= 0.95;

  RGBColor positKolor = new RGBColor(0);
  for (Slupek ten : slupki) {
    if (ten.visible) {
      meanBackground((int) ten.x, (int) (ten.y - obszarY), (int) ten.getBarWidth(), positKolor);
      ten.setBarColor(positKolor.toColor());

      float eR = (positKolor.b / 255.0) * 0.3
               * (positKolor.g / 255.0) * 0.45
               * (positKolor.r / 255.0) * 0.3;
      eR = 1.0 + eR - 0.005; // koszty stałe
      ten.setBarHeight(ten.getBarHeight() * eR);

      if (ten.getBarHeight() >= limit) {
        ten.setBarHeight(limit);
      } else if (ten.getBarHeight() < 0.5) {
        ten.visible = false; // umarł
      }
    } else {
      if (random(1) < 0.003333) {
        ten.visible = true;
      }
    }
  }

  if (stepCounter > 1800 || stopRequest > 0) {
    println("Stop requested on '" + modelTitle + "'");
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

void mouseClicked() {
  if (mouseEvent != null && mouseEvent.getClickCount() == 2 && state == 0) {
    stopRequest++;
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

  float getBarWidth() { return barWidth; }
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