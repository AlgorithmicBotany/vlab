// Loaded only by the installed-workflow test via QT_QPA_GENERIC_PLUGINS.
#include <QtWidgets>
#include <QOpenGLWidget>
#include <QTimer>

namespace {
QString evidence(const QString &name) {
  return qEnvironmentVariable("VLAB_TEST_DIR") + "/" + name;
}

void report(const QString &name, const QString &value = {}) {
  QSaveFile file(evidence(name));
  const QByteArray data = value.toUtf8();
  if (!file.open(QIODevice::WriteOnly) || file.write(data) != data.size() ||
      !file.commit())
    qFatal("Cannot write test evidence");
}

QAction *findAction(const QString &text, const QString &menuTitle = {}) {
  for (QWidget *widget : QApplication::allWidgets()) {
    auto menu = qobject_cast<QMenu *>(widget);
    if (!menu || (!menuTitle.isEmpty() && menu->title() != menuTitle))
      continue;
    for (QAction *action : menu->actions())
      if (action->text().remove('&') == text)
        return action;
  }
  return nullptr;
}

// The test OOFS has one node. Find its hit area without assuming font metrics.
bool selectRoot(QAction *get) {
  for (QWidget *view : QApplication::allWidgets()) {
    if (!view->isVisible() || !view->inherits("QTGLbrowser"))
      continue;
    for (int x = 1; x < view->width(); x += 2) {
      for (int offset = 0; offset <= 30; offset += 3) {
        for (int y : {view->height() / 2 + offset, view->height() / 2 - offset}) {
          const QPoint point(x, y);
          QMouseEvent press(QEvent::MouseButtonPress, point, view->mapToGlobal(point),
                            Qt::LeftButton, Qt::LeftButton, Qt::NoModifier);
          QMouseEvent release(QEvent::MouseButtonRelease, point, view->mapToGlobal(point),
                              Qt::LeftButton, Qt::NoButton, Qt::NoModifier);
          QApplication::sendEvent(view, &press);
          QApplication::sendEvent(view, &release);
          if (get->isEnabled())
            return true;
        }
      }
    }
  }
  return false;
}

void checkEditor() {
  const QString marker = qEnvironmentVariable("VLAB_TEST_MARKER");
  for (QWidget *widget : QApplication::allWidgets()) {
    auto editor = qobject_cast<QPlainTextEdit *>(widget);
    if (!editor || !editor->isVisible() || editor->toPlainText().isEmpty())
      continue;
    if (qEnvironmentVariable("VLAB_TEST_PHASE") == "edit") {
      auto save = findAction("Save");
      if (!save)
        return;
      editor->moveCursor(QTextCursor::End);
      editor->insertPlainText("\n" + marker + "\n");
      save->trigger();
    } else if (!editor->toPlainText().contains(marker)) {
      report("failure", "Reopened editor lost the saved text");
      return;
    }
    report("editor-ready");
    return;
  }
}

void capturePlant() {
  static QImage previous;
  for (auto widget : QApplication::allWidgets()) {
    auto canvas = qobject_cast<QOpenGLWidget *>(widget);
    if (!canvas || !canvas->inherits("glcanvas") || !canvas->isVisible() || !canvas->isValid())
      continue;
    if (canvas->window()->size() != QSize(600, 600)) {
      canvas->window()->resize(600, 600);
      return;
    }
    // CPFG can show a cleared buffer before the first derivation is drawn.
    const QImage frame = canvas->grabFramebuffer();
    if (frame.isNull() || frame != previous) {
      previous = frame;
      return;
    }
    const QRgb background = frame.pixel(0, 0);
    for (int y = 0; y < frame.height(); y += 4) {
      for (int x = 0; x < frame.width(); x += 4) {
        if (frame.pixel(x, y) == background)
          continue;
        if (!frame.save(evidence("frame.png")))
          report("failure", "Cannot save CPFG frame");
        else
          report("frame-ready", QDir::currentPath());
        return;
      }
    }
  }
}

void advance(const QString &app) {
  if (QFile::exists(evidence("finish"))) {
    report(app + ".done");
    QCoreApplication::exit(0);
    return;
  }
  static bool launched = false;
  static bool saving = false;
  for (auto w : QApplication::topLevelWidgets()) {
    if (!w->isVisible())
      continue;
    if (saving && w->inherits("ObjectMessageBox")) {
      for (auto button : w->findChildren<QPushButton *>()) {
        if (button->text() == "Save") {
          button->click();
          return;
        }
      }
    }
    if (auto message = qobject_cast<QMessageBox *>(w)) {
      report("failure", app + ": " + message->text() + " " + message->informativeText());
      return;
    }
  }
  if (app == "browser" && !launched) {
    auto get = findAction("Get");
    if (get && selectRoot(get)) {
      launched = true;
      report("selected");
      get->trigger();
    }
  } else if (app == "object") {
    auto connected = findAction("Position object");
    const bool generate = qEnvironmentVariable("VLAB_TEST_PHASE") == "generate";
    auto action = generate ? findAction("generate", "model") : findAction("Test description");
    if (!launched && action && action->isEnabled() && connected && connected->isEnabled()) {
      launched = true;
      report("lab", QDir::currentPath());
      action->trigger();
    }
    if (!saving && QFile::exists(evidence("save"))) {
      auto save = findAction("Save changes");
      if (save && save->isEnabled()) {
        saving = true;
        save->trigger();
        report("saved");
      }
    }
  } else if (app == "vlabTextEdit" && !QFile::exists(evidence("editor-ready"))) {
    checkEditor();
  } else if (app == "cpfg" && !QFile::exists(evidence("frame-ready"))) {
    capturePlant();
  }
}
} // namespace

class WorkflowDriver : public QGenericPlugin {
  Q_OBJECT
  Q_PLUGIN_METADATA(IID QGenericPluginFactoryInterface_iid FILE "plugin.json")

public:
  QObject *create(const QString &key, const QString &) override {
    if (key != "vlabworkflow" || qEnvironmentVariableIsEmpty("VLAB_TEST_DIR"))
      return nullptr;
    const QFileInfo binary(QCoreApplication::applicationFilePath());
    const QString app = binary.fileName();
    if (app != "browser" && app != "object" && app != "vlabTextEdit" && app != "cpfg")
      return nullptr;

    // Save changes enters a nested event loop. Schedule the next poll before
    // triggering the action so the driver can confirm the modal dialog.
    auto timer = new QTimer(this);
    timer->setSingleShot(true);
    connect(timer, &QTimer::timeout, this, [app, binary, timer]() {
      timer->start(120);
      if (!QFile::exists(evidence(app + ".json"))) {
        QJsonObject info{{"binary", binary.canonicalFilePath()},
                         {"qt", qVersion()}, {"pid", QCoreApplication::applicationPid()},
                         {"display", QGuiApplication::platformName()},
                         {"scale", QGuiApplication::primaryScreen()->devicePixelRatio()}};
        report(app + ".json", QJsonDocument(info).toJson());
      }
      advance(app);
    });
    timer->start(120);
    return timer;
  }
};

#include "driver.moc"
