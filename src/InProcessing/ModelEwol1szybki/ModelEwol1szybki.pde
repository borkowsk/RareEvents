// ModelEvol1_fast.pde — przyspieszony port z ActionScript 3 (Processing 4)
// Oto przyspieszona wersja ModelEvol1.pde:
// * trzyma stan w płaskiej tablicy int[] simPixels i kopiuje ją do obszar.pixels
//   dopiero na koniec klatki (przez arraycopy),
//
// * używa szybkiego java.util.SplittableRandom
//   (albo ThreadLocalRandom — w Processing 4 standardowy random() ma dodatkowy narzut
//    i sprawdzenia),
//
// * wygaszanie robi czarną nakładką z alfą zamiast tint(), a przy
//   P2D masz też akcelerację GPU.
//
// Jeśli na Twoim komputerze P2D ma sterownik, który wolno uploaduje teksturę co klatkę,
// możesz dla testu zmienić size(iniWidth, iniHeight, P2D) na size(iniWidth, iniHeight)
// i zostawić resztę — często sam SplittableRandom + simPixels już robi różnicę.
// W razie czego możesz też odpalać simulationStep() 2–3 razy na draw()
// (odpowiednik szybszego ENTER_FRAME).

import java.util.SplittableRandom;

int iniWidth = 1024;
int iniHeight = 600;
String modelTitle = "Model ewolucji #1";

PImage obszar;
int[] simPixels;
int[] bits;

SplittableRandom rng = new SplittableRandom();

float titleAlpha = 1.0;
float fadeAlpha = 1.0;
int titleColor = 0xFF000000;
int state = 0; // 0 = symulacja, 1 = wygaszanie
int stopRequest = 0;

final int[] moveX = { 1,  0, -1,  1,  0, -1, -1,  1, 0};
final int[] moveY = { 1,  1,  1, -1, -1, -1,  0,  0, 0};

void settings() {
  size(iniWidth, iniHeight, P2D);
}

void setup() {
  surface.setTitle(modelTitle);
  frameRate(200);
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
  simPixels = new int[w * h];

  simPixels[(h / 2) * w + (w / 2)] = 0xFF000001;
  syncPixels();

  titleAlpha = 1.0;
  fadeAlpha = 1.0;
  titleColor = color(rng.nextInt(256), rng.nextInt(256), rng.nextInt(256));
  stopRequest = 0;
  state = 0;
}

void syncPixels() {
  obszar.loadPixels();
  System.arraycopy(simPixels, 0, obszar.pixels, 0, simPixels.length);
  obszar.updatePixels();
}

int mozeMutuj(int parent) {
  int poz = rng.nextInt(240 * 1000);
  if (poz > 23) return parent;
  return parent ^ (1 << poz); // kanał alpha 24..31 pozostaje nietknięty
}

int lepsze(int f, int s) {
  int ileWF = bits[(f >>> 16) & 0xFF] + bits[(f >>> 8) & 0xFF] + bits[f & 0xFF];
  int ileWS = bits[(s >>> 16) & 0xFF] + bits[(s >>> 8) & 0xFF] + bits[s & 0xFF];
  return ileWF - ileWS;
}

void simulationStep() {
  titleAlpha *= 0.95;

  int w = obszar.width;
  int h = obszar.height;
  int fullSize = w * h;
  int mc = fullSize / 10;
  int ileBialych = 0;
  int[] px = simPixels;

  for (int i = 0; i < mc; i++) {
    int pos = rng.nextInt(fullSize);
    int x = pos % w;
    int y = pos / w;

    int dir = rng.nextInt(8);
    int nx = x + moveX[dir];
    int ny = y + moveY[dir];
    if (nx < 0) nx += w; else if (nx >= w) nx -= w;
    if (ny < 0) ny += h; else if (ny >= h) ny -= h;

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
      px[idx1] = (rng.nextDouble() < 0.75) ? mozeMutuj(first) : second;
    } else if (firstA == 0 && secondA != 0) {
      px[idx1] = second;
      px[idx2] = (rng.nextDouble() < 0.75) ? mozeMutuj(second) : first;
    } else {
      if (first == second) {
        px[idx2] = mozeMutuj(second);
      } else {
        int fvS = lepsze(first, second);
        if (fvS > 0) px[idx2] = 0x00000000;
        else if (fvS < 0) px[idx1] = 0x00000000;
      }
    }
  }

  syncPixels();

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

  image(obszar, 0, 0, width, height);

  if (fadeAlpha < 0.999) {
    noStroke();
    fill(0, (1.0 - max(0, fadeAlpha)) * 255);
    rect(0, 0, width, height);
  }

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