// ModelPierwszy.pde — samodzielny port z ActionScript 3 na Processing 4.
// ModelPierwszy wraz z logiką klas Slupek, Scenka i RGBColor
// Najważniejsze różnice i pułapki z oryginału
// * Błąd/ciekawostka w RGBColor.toColor() — w oryginale przypisujesz Kolor.g = 0x00CC00, 
//   a toColor() przycina składowe do 255. W kodzie wyżej zostawiłem ten efekt (z komentarzem), 
//   żeby zachować zgodność z oryginałem, ale jeśli chcesz odcień zieleni, zmień g na 0xCC.   
// * Bezpiecznik pętli positionFree — w AS3 while (!PositionFree(...)) mogło zawiesić skrypt przy 
//   bardzo gęstym upakowaniu, więc dodałem limit prób guards < 1000.   
// * Brak Tweener i listy wyświetlania Flasha — powiększanie/usypianie wielu scenek ze Scenka.as 
//   nie jest tu potrzebne, bo to osobny szkic; dodałem za to szybki reset klawiszem R.   

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model #1 - const*A";

ArrayList<Slupek> slupki = new ArrayList<Slupek>();
float limit;
float szansa = 0;
float titleAlpha = 1.0;
int state = 0; // 0 = symulacja, 1 = wygaszanie po zakończeniu

PGraphics bgLayer;

void settings() {
  size(iniWidth, iniHeight);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(30); // w AS3 w komentarzu pojawia się ~10 fps przy wygaszaniu, ale 30 daje płynniejszy podgląd
  bgLayer = createBackground(width, height);
  initialise();
}

PGraphics createBackground(int w, int h) {
  PGraphics pg = createGraphics(w, h);
  pg.beginDraw();

  // Przybliżenie gradientu radialnego ze Scenka.as (0xAAAAFF -> 0x5555AA)
  float cx = w * 0.5;
  float cy = h * 0.5;
  float maxR = dist(0, 0, cx, cy);
  int steps = 40;
  pg.noStroke();
  for (int i = steps; i >= 1; i--) {
    float t = i / (float) steps;
    int col = lerpColor(color(0xAA, 0xAA, 0xFF), color(0x55, 0x55, 0xAA), 1.0 - t);
    pg.fill(col);
    float r = maxR * t * 1.4;
    pg.ellipse(cx, cy, r * 2, r * 2);
  }

  // Zielony pas na dole sceny z ModelPierwszy.as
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

boolean positionFree(int posX, int posY) {
  for (Slupek s : slupki) {
    if ((int) s.x == posX && (int) s.y == posY) {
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
  final float szerokoscSlupka = 10;
  final float konieczneMiejsce = szerokoscSlupka + 3;

  float miejsc = ((iniWidth - Rz * Slupek.vertDeph) / konieczneMiejsce) - 1;
  float xKrok = (iniWidth - Rz * Slupek.vertDeph) / (miejsc + 1);

  limit = begYpos - 2 * Slupek.vertDeph;
  slupki.clear();

  int perRow = N / Rz;
  for (int j = 0; j < Rz; j++) {
    int posY = (int) (begYpos + j * odlegloscPionowa);
    for (int i = 0; i < perRow; i++) {
      int randPosX;
      int guards = 0;
      do {
        randPosX = (int) ((Rz - j) * Slupek.vertDeph + floor(random(miejsc)) * xKrok);
        guards++;
      } while (!positionFree(randPosX, posY) && guards < 1000);

      // UWAGA: w oryginale RGBColor.toColor() przycina składowe > 255,
      // więc g = 0x00CC00 (52224) staje się 255 (czysty zielony).
      RGBColor kolor = new RGBColor(0);
      kolor.r = (int) (100 + random(100));
      kolor.g = 0x00CC00;

      Slupek kolejny = new Slupek(randPosX, posY, szerokoscSlupka, 1, kolor.toColor());
      kolejny.visible = false;
      slupki.add(kolejny);
    }
  }

  if (random(1) < 0.8) {
    int losowyIndeks = (int) random(slupki.size());
    Slupek pierwszy = slupki.get(losowyIndeks);
    pierwszy.visible = true;
    pierwszy.setBarColor(0xFFCC00);
  } else {
    for (Slupek s : slupki) {
      s.visible = true;
    }
  }

  szansa = 0;
  titleAlpha = 1.0;
  state = 0;
}

void draw() {
  image(bgLayer, 0, 0);

  if (state == 0) {
    simulationStep();
  } else {
    afterLastStep();
  }

  for (Slupek s : slupki) {
    if (s.visible) {
      s.draw(g);
    }
  }

  drawTitle();
}

void simulationStep() {
  boolean bedzieKoniec = false;
  titleAlpha *= 0.95;

  for (Slupek s : slupki) {
    if (s.visible) {
      s.setBarHeight(s.getBarHeight() * 1.03);
      if (s.getBarHeight() >= limit) {
        bedzieKoniec = true;
      }
    } else {
      if (random(1) < szansa) {
        s.visible = true;
      }
    }
  }

  szansa += 0.00002;

  if (bedzieKoniec) {
    state = 1;
  }
}

void afterLastStep() {
  boolean bedzieKoniec = false;

  for (Slupek s : slupki) {
    if (s.visible) {
      s.alpha -= 0.05;
      if (s.alpha <= 0) {
        bedzieKoniec = true;
      }
    }
  }

  if (bedzieKoniec) {
    initialise();
  }
}

void drawTitle() {
  float a = titleAlpha;
  if (mouseX >= 0 && mouseX < width && mouseY >= 0 && mouseY < height && state == 0) {
    // Subtelne podbicie tytułu przy najechaniu (odpowiednik onMouseOver ze Scenka.as)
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