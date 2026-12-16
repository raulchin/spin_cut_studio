import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    excludeProjectsFromBackup()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func excludeProjectsFromBackup() {
    do {
      var projects = try FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask,
        appropriateFor: nil, create: true
      ).appendingPathComponent("projects", isDirectory: true)
      try FileManager.default.createDirectory(at: projects, withIntermediateDirectories: true)
      var resources = URLResourceValues()
      resources.isExcludedFromBackup = true
      try projects.setResourceValues(resources)
    } catch {
      NSLog("No se pudo excluir el directorio de proyectos de la copia de seguridad.")
    }
  }
}
