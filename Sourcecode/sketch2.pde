import android.graphics.Typeface; // Wichtig: Ganz oben im Sketch einfügen!
import android.app.Activity;
import android.content.ClipboardManager;
import android.content.ClipData;
import android.widget.Toast;
import android.app.AlertDialog;        // Für den Eingabedialog
import android.content.DialogInterface; // Für die Dialog-Buttons
import android.widget.EditText;         // Für das Eingabefeld

// ===============================
//   TIME LOGGER – APDE VERSION
// ===============================

ArrayList<String> times = new ArrayList<String>();
String filename = "times.txt";
String titleFilename = "title.txt"; // Speicherdatei für den Custom-Titel

String listTitle = "Gespeicherte Zeiten"; // Standard-Titel

String currentTime;
boolean manualMode = false; 
int mHour, mMinute, mSecond; 

float btnH = 120;
float btnW;
float yBtn;

// Drag-and-Scroll Variablen
int selectedComponent = -1; // -1 = Keine, 0 = Stunde, 1 = Minute, 2 = Sekunde
float startY = 0;
int startValue = 0;
float pixelsPerUnit = 50; // Angepasst für präzisere Steuerung!

// Hitboxen für die Zeitelemente
float xHr, xMin, xSec;
float timeY = 220;
float textRadius = 60; // Klick-Radius für die Zahlen

// Farbpalette für die LED-Zeitanzeige
color ledRed = color(255, 35, 25);
color manualActiveColor = color(255, 170, 30);
color manualIdleColor = color(255, 105, 75);

// Variablen für den Long-Press-Detect
int pressStartTime = 0;
int longPressDuration = 500; // Dauer in Millisekunden für einen "langen Klick"
boolean titlePressed = false; // Tracker für Titel-Long-Press

void setup() {
  fullScreen();
  textAlign(CENTER, CENTER);
  textSize(40);

  btnW = width/3.0;
  // Buttons wandern ein Stück nach oben, um Platz für den Titel darunter zu machen
  yBtn = height - btnH - 190; 
  
  // Berechnete X-Positionen für Stunde, Minute, Sekunde bei Center-Ausrichtung
  xHr  = width/2 - 130;
  xMin = width/2;
  xSec = width/2 + 130;

  resetToLiveTime();
  loadTimes();
  loadTitle(); // Lädt den gespeicherten Titel
}

void draw() {
  if (!manualMode) {
    resetToLiveTime();
  } else {
    currentTime = nf(mHour, 2) + ":" + nf(mMinute, 2) + ":" + nf(mSecond, 2);
  }

  background(40);

  fill(200);
  textSize(60);
  text("Aktuelle Zeit:", width/2, 120);
  
  // Zeitanzeige trennen, damit wir die Elemente einzeln färben/steuern können
  textSize(80);
  
  // Stunden
  fill(manualMode && selectedComponent == 0 ? manualActiveColor : (manualMode ? manualIdleColor : ledRed));
  text(nf(mHour, 2), xHr, timeY);
  
  // Doppelpunkt
  fill(manualMode ? manualIdleColor : ledRed);
  text(":", width/2 - 65, timeY - 5);
  
  // Minuten
  fill(manualMode && selectedComponent == 1 ? manualActiveColor : (manualMode ? manualIdleColor : ledRed));
  text(nf(mMinute, 2), xMin, timeY);
  
  // Doppelpunkt
  fill(manualMode ? manualIdleColor : ledRed);
  text(":", width/2 + 65, timeY - 5);
  
  // Sekunden
  fill(manualMode && selectedComponent == 2 ? manualActiveColor : (manualMode ? manualIdleColor : ledRed));
  text(nf(mSecond, 2), xSec, timeY);

  // Dynamischer Titel (wird farblich hervorgehoben, wenn gedrückt gehalten)
  if (titlePressed && (millis() - pressStartTime) > longPressDuration) {
    fill(255, 150, 0); // Visuelles Feedback für Long-Press auf dem Titel
  } else {
    fill(200);
  }
  textSize(60);
  text(listTitle + " (" + times.size() + "/42):", width/2, 330);

  // -----------------------------------------------------------------
  // DYNAMISCHE SPALTENBERECHNUNG (Nacheinander nach unten befüllen)
  // -----------------------------------------------------------------
  int totalItems = times.size();
  int maxPerColumn = 14; 
  
  int columns = 1;
  if (totalItems > 28) {
    columns = 3;
  } else if (totalItems > 14) {
    columns = 2;
  }

  if (columns == 1) textSize(75);
  else if (columns == 2) textSize(65);
  else textSize(55);

  float startYList = 420; // Startpunkt der Liste
  float rowHeight = (columns == 3) ? 80 : 95; 

  for (int i = 0; i < totalItems; i++) {
    int col = i / maxPerColumn; 
    int row = i % maxPerColumn; 

    float xPos;
    if (columns == 1) {
      xPos = width / 2;
    } else if (columns == 2) {
      xPos = (col == 0) ? width * 0.3 : width * 0.7;
    } else { 
      xPos = (col == 0) ? width * 0.2 : ((col == 1) ? width * 0.5 : width * 0.8);
    }

    float yPos = startYList + (row * rowHeight);
    
    // Sicherheitsprüfung angepasst: Stoppt rechtzeitig vor der Anleitung
    if (yPos < yBtn - 160) {
      text(times.get(i), xPos, yPos);
    }
  }

  // -----------------------------------------------------------------
  // ANLEITUNG (Jetzt ÜBER den Buttons platziert)
  // -----------------------------------------------------------------
  fill(150); 
  textSize(35); 
  float infoYStart = yBtn - 140; // Direkt über den Buttons ausgerichtet
  text("Zeit ändern: Scroll", width/2, infoYStart);
  text("Zeit löschen: ADD lange drücken", width/2, infoYStart + 45);
  text("Kopieren: Titel tippen | Ändern: Titel halten", width/2, infoYStart + 90); 

  drawButtons();
  drawElegantTitle();
}

void resetToLiveTime() {
  mHour = hour();
  mMinute = minute();
  mSecond = second();
  currentTime = nf(mHour, 2) + ":" + nf(mMinute, 2) + ":" + nf(mSecond, 2);
  manualMode = false;
  selectedComponent = -1;
}

void drawElegantTitle() {
  String title = "TimeLogger #2"; 
  float tx = width / 2;
  float ty = height - 120; // Ganz unten platziert (Zentriert im 140px Leerraum)
  float ts = 140; // Leicht skaliert für den unteren Bereich                
  
  textSize(ts);
  textAlign(CENTER, CENTER);

  drawUltraBoldText(title, tx - 3.5, ty - 3.5, color(10, 150));
  drawUltraBoldText(title, tx - 1.5, ty - 1.5, color(20, 220));
  drawUltraBoldText(title, tx + 2.5, ty + 2.5, color(255, 50));
  drawUltraBoldText(title, tx + 1, ty + 1, color(200, 120));
  drawUltraBoldText(title, tx, ty, color(32));
}

void drawUltraBoldText(String txt, float x, float y, color c) {
  fill(c);
  int thickness = 4;
  for (int dx = -thickness; dx <= thickness; dx++) {
    for (int dy = -thickness; dy <= thickness; dy++) {
      if (dx*dx + dy*dy <= thickness*thickness) {
        text(txt, x + dx, y + dy);
      }
    }
  }
}

void drawButtons() {
  fill(200, 255, 200);
  rect(0, yBtn, btnW, btnH);
  fill(0);
  textSize(40);
  text("OK", btnW/2, yBtn + btnH/2);

  fill(255, 200, 200);
  rect(btnW, yBtn, btnW, btnH);
  fill(0);
  text("RESET", btnW + btnW/2, yBtn + btnH/2);

  if (times.size() >= 42) {
    fill(120); 
  } else if (mousePressed && mouseY > yBtn && mouseY < yBtn + btnH && mouseX > btnW*2 && (millis() - pressStartTime) > longPressDuration && !titlePressed) {
    fill(255, 150, 150); 
  } else {
    fill(200, 200, 255);
  }
  rect(btnW*2, yBtn, btnW, btnH);
  fill(0);
  
  if (times.size() >= 42) {
    text("VOLL", btnW*2 + btnW/2, yBtn + btnH/2);
  } else {
    text("ADD", btnW*2 + btnW/2, yBtn + btnH/2);
  }
}

void mousePressed() {
  pressStartTime = millis();
  titlePressed = false;

  // 1. Klick auf die Zeitelemente oben
  if (dist(mouseX, mouseY, xHr, timeY) < textRadius) {
    selectedComponent = 0;
    startY = mouseY;
    startValue = mHour;
    manualMode = true;
    return;
  } else if (dist(mouseX, mouseY, xMin, timeY) < textRadius) {
    selectedComponent = 1;
    startY = mouseY;
    startValue = mMinute;
    manualMode = true;
    return;
  } else if (dist(mouseX, mouseY, xSec, timeY) < textRadius) {
    selectedComponent = 2;
    startY = mouseY;
    startValue = mSecond;
    manualMode = true;
    return;
  }

  // 2. Klick auf die Buttons (Hitbox auf die neue Position yBtn begrenzt)
  if (mouseY > yBtn && mouseY < yBtn + btnH) {
    if (mouseX < btnW) {
      Activity act = this.getActivity();
      act.finish();
    } else if (mouseX > btnW && mouseX < btnW*2) {
      times.clear();
      saveTimes();
      resetToLiveTime();
    }
    return;
  }

  // 3. Klick auf den Titel-Bereich registrieren
  if (mouseY > 290 && mouseY < 370 && mouseX > width*0.05 && mouseX < width*0.95) {
    titlePressed = true;
  }
}

void mouseReleased() {
  int clickDuration = millis() - pressStartTime;

  // Wenn der Titel-Bereich losgelassen wird
  if (titlePressed && mouseY > 290 && mouseY < 370 && mouseX > width*0.05 && mouseX < width*0.95) {
    titlePressed = false; // Direkt zurücksetzen
    
    if (clickDuration > longPressDuration) {
      // LANGE GEDRÜCKT: Text ändern
      openTitleInputDialog();
    } else {
      // KURZ GEDRÜCKT: Titel + Liste in Zwischenablage kopieren
      StringBuilder allTimes = new StringBuilder();
      
      // 1. Den aktuellen Titel als Überschrift hinzufügen
      allTimes.append(listTitle).append(":\n");
      
      // 2. Die Zeiten hinzufügen (falls vorhanden)
      if (times.size() > 0) {
        for (String t : times) {
          allTimes.append(t).append("\n");
        }
      } else {
        allTimes.append("(Keine Zeiten gespeichert)");
      }
      
      // Alles in die Zwischenablage jagen
      copyToClipboard(allTimes.toString().trim());
    }
    return;
  }

  // Hitbox-Prüfung für ADD-Button (nur wenn nicht der Titel aktiv war)
  if (!titlePressed && mouseY > yBtn && mouseY < yBtn + btnH && mouseX > btnW*2) {
    if (clickDuration > longPressDuration) {
      if (times.size() > 0) {
        times.remove(times.size() - 1);
        saveTimes();
      }
    } else {
      if (times.size() < 42) {
        times.add(currentTime);
        saveTimes();
      }
    }
    resetToLiveTime();
  }

  selectedComponent = -1;
  titlePressed = false;
}


void mouseDragged() {
  if (selectedComponent != -1) {
    float deltaY = startY - mouseY;
    int valueChange = int(deltaY / pixelsPerUnit);
    
    if (selectedComponent == 0) {
      mHour = (startValue + valueChange) % 24;
      if (mHour < 0) mHour += 24;
    } 
    else if (selectedComponent == 1) {
      mMinute = (startValue + valueChange) % 60;
      if (mMinute < 0) mMinute += 60;
    } 
    else if (selectedComponent == 2) {
      mSecond = (startValue + valueChange) % 60;
      if (mSecond < 0) mSecond += 60;
    }
  }
}


// Öffnet das Android-Eingabefenster auf dem UI-Thread
void openTitleInputDialog() {
  final Activity activity = this.getActivity();
  
  activity.runOnUiThread(new Runnable() {
    public void run() {
      AlertDialog.Builder builder = new AlertDialog.Builder(activity);
      builder.setTitle("Titel ändern");

      // Eingabefeld im Dialog erstellen
      final EditText input = new EditText(activity);
      input.setText(listTitle);
      input.setSelectAllOnFocus(true);
      builder.setView(input);

      // Speichern-Button
      builder.setPositiveButton("Speichern", new DialogInterface.OnClickListener() {
        @Override
        public void onClick(DialogInterface dialog, int which) {
          String text = input.getText().toString().trim();
          if (text.length() > 0) {
            listTitle = text;
            saveTitle();
          }
        }
      });

      // Abbrechen-Button
      builder.setNegativeButton("Abbrechen", new DialogInterface.OnClickListener() {
        @Override
        public void onClick(DialogInterface dialog, int which) {
          dialog.cancel();
        }
      });

      builder.show();
    }
  });
}

void loadTimes() {
  String[] loaded = loadStrings(filename);
  times = new ArrayList<String>();
  if (loaded != null) {
    for (String s : loaded) times.add(s);
  }
}

void saveTimes() {
  saveStrings(filename, times.toArray(new String[0]));
}

// Neuen Titel dauerhaft speichern
void saveTitle() {
  String[] temp = { listTitle };
  saveStrings(titleFilename, temp);
}

// Gespeicherten Titel beim Start laden
void loadTitle() {
  String[] loaded = loadStrings(titleFilename);
  if (loaded != null && loaded.length > 0) {
    listTitle = loaded[0];
  }
}

void copyToClipboard(final String text) {
  final Activity activity = this.getActivity();
  
  activity.runOnUiThread(new Runnable() {
    public void run() {
      ClipboardManager clipboard = (ClipboardManager) activity.getSystemService(Activity.CLIPBOARD_SERVICE);
      ClipData clip = ClipData.newPlainText("Copied Times", text);
      clipboard.setPrimaryClip(clip);
      
      Toast.makeText(activity, "Ganze Liste kopiert!", Toast.LENGTH_SHORT).show();
    }
  });
}
