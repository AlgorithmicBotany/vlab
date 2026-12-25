#include <iostream>
#include <QCoreApplication>
#include "platform.h"

int main(int argc, char **argv) {
  QCoreApplication app(argc, argv);
  Vlab::UpdateBinLog log;
  const bool success = Vlab::generateLaunchers(Vlab::getVlabRoot(), log);
  for (const auto &line : log)
    std::cerr << line << '\n';
  return success ? 0 : 1;
}
