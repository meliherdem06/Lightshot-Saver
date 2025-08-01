//
//  ContentView.swift
//  Gorselkaydedici
//
//  Created by Melih Erdem on 01.08.25.
//

import SwiftUI
import Foundation
import AppKit
import WebKit

// AppleScript ile Chrome'dan HTML içeriği çek
func getHTMLFromSafari(url: String) -> String? {
    let appleScript = """
    tell application \"Google Chrome\"
        launch
        delay 2
        activate
        delay 1
        set theURL to \"\(url)\"
        if not (exists window 1) then
            make new window
        end if
        set URL of active tab of window 1 to theURL
        delay 3
        set pageSource to execute front window's active tab javascript \"document.documentElement.outerHTML\"
        return pageSource
    end tell
    """
    var error: NSDictionary?
    if let scriptObject = NSAppleScript(source: appleScript) {
        let output = scriptObject.executeAndReturnError(&error)
        if let html = output.stringValue {
            return html
        } else {
            print("AppleScript error: \(error?.description ?? "unknown")")
        }
    }
    return nil
}

struct ContentView: View {
    @StateObject private var downloadManager = DownloadManager()
    @State private var startNumber: String = ""
    @State private var isDownloading = false
    @State private var isAutoMode = false
    @State private var autoModeDuration: Double = 15 // 15 dakika varsayılan
    @State private var currentPreviewURL: String = ""
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Lightshot Saver")
                .font(.largeTitle)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Başlangıç Numarası:")
                    .font(.headline)
                
                TextField("Örn: 627366", text: $startNumber)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
            }
            .padding(.horizontal)
            
            // Auto Mode Toggle
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Toggle("Otomatik Mod", isOn: $isAutoMode)
                        .font(.headline)
                        .toggleStyle(SwitchToggleStyle())
                }
                
                if isAutoMode {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Süre: \(Int(autoModeDuration)) dakika")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Slider(value: $autoModeDuration, in: 5...30, step: 1)
                            .accentColor(.blue)
                    }
                }
            }
            .padding(.horizontal)
            
            // Current Number Display
            if isDownloading {
                VStack(spacing: 5) {
                    Text("Mevcut Sayı:")
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text("\(downloadManager.currentNumber)")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                }
                .padding(.horizontal)
            }
            
            // Statistics
            HStack(spacing: 30) {
                VStack {
                    Text("\(downloadManager.downloadedCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Başarılı")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text("\(downloadManager.failedCount)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                    Text("Başarısız")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal)
            
            // Control Buttons
            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Button(action: {
                        if let number = Int(startNumber) {
                            if isAutoMode {
                                downloadManager.startAutoDownload(from: number, duration: autoModeDuration)
                            } else {
                                downloadManager.startDownload(from: number)
                            }
                        }
                    }) {
                        Text(isDownloading ? "İndiriliyor..." : "İndirmeye Başla")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isDownloading ? Color.gray : Color.blue)
                            .cornerRadius(10)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(isDownloading || startNumber.isEmpty)
                    
                    Button(action: {
                        downloadManager.stopDownload()
                    }) {
                        Text("Durdur")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red)
                            .cornerRadius(10)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .disabled(!isDownloading)
                }
                
                Button(action: {
                    let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                    let downloadsFolder = documentsPath.appendingPathComponent("Downloads")
                    NSWorkspace.shared.open(downloadsFolder)
                }) {
                    HStack {
                        Image(systemName: "folder")
                        Text("Klasöre Git")
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .cornerRadius(10)
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal)
            
            if isDownloading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
                    .scaleEffect(1.2)
            }
            
            // WebView Preview
            if !currentPreviewURL.isEmpty {
                VStack(spacing: 10) {
                    Text("Önizleme:")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    WebView(url: currentPreviewURL)
                        .frame(height: 300)
                        .cornerRadius(10)
                        .shadow(radius: 5)
                }
                .padding(.horizontal)
            }
            
            Spacer()
            
            Text("Designed By Melih Erdem")
                .font(.caption)
                .foregroundColor(.secondary)
                .padding(.bottom)
        }
        .padding()
        .onChange(of: downloadManager.isDownloading) { downloading in
            isDownloading = downloading
        }
        .onChange(of: downloadManager.currentNumber) { number in
            // Update preview when current number changes
            currentPreviewURL = "https://prnt.sc/\(String(number))"
        }
    }
}

struct WebView: NSViewRepresentable {
    let url: String
    
    func makeNSView(context: Context) -> WKWebView {
        let webView = WKWebView()
        webView.navigationDelegate = context.coordinator
        
        if let url = URL(string: url) {
            let request = URLRequest(url: url)
            webView.load(request)
        }
        
        return webView
    }
    
    func updateNSView(_ nsView: WKWebView, context: Context) {
        if let url = URL(string: url) {
            let request = URLRequest(url: url)
            nsView.load(request)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        var parent: WebView
        
        init(_ parent: WebView) {
            self.parent = parent
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Sayfa yüklendiğinde yapılacak işlemler
        }
        
        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            print("WebView yükleme hatası: \(error)")
        }
    }
}

class DownloadManager: ObservableObject {
    @Published var downloadedCount = 0
    @Published var failedCount = 0
    @Published var currentNumber = 0
    @Published var progress: Double = 0.0
    @Published var isDownloading = false
    
    private var currentTask: Task<Void, Never>?
    
    func startDownload(from startNumber: Int) {
        print("DownloadManager.startDownload called with: \(startNumber)")
        guard !isDownloading else { 
            print("Already downloading, returning")
            return 
        }
        
        // Reset counters when starting
        downloadedCount = 0
        failedCount = 0
        currentNumber = startNumber
        progress = 0.0
        
        isDownloading = true
        print("isDownloading set to true")
        
        currentTask = Task {
            print("Starting downloadImages task")
            await downloadImages(startNumber: startNumber)
            print("downloadImages task completed")
        }
    }
    
    func stopDownload() {
        print("DownloadManager.stopDownload called")
        isDownloading = false
        currentTask?.cancel()
        currentTask = nil
        print("Download stopped")
    }
    
    func resetCounters() {
        downloadedCount = 0
        failedCount = 0
        currentNumber = 0
        progress = 0.0
    }
    
    func startAutoDownload(from startNumber: Int, duration: Double) {
        print("DownloadManager.startAutoDownload called with: \(startNumber), duration: \(duration) minutes")
        guard !isDownloading else { 
            print("Already downloading, returning")
            return 
        }
        
        // Reset counters when starting
        downloadedCount = 0
        failedCount = 0
        currentNumber = startNumber
        progress = 0.0
        
        isDownloading = true
        print("isDownloading set to true")
        
        currentTask = Task {
            print("Starting auto downloadImages task")
            await autoDownloadImages(startNumber: startNumber, durationMinutes: duration)
            print("auto downloadImages task completed")
        }
    }
    
    private func autoDownloadImages(startNumber: Int, durationMinutes: Double) async {
        print("autoDownloadImages started with startNumber: \(startNumber), duration: \(durationMinutes) minutes")
        var currentNum = startNumber
        let startTime = Date()
        let durationSeconds = durationMinutes * 60
        
        while isDownloading {
            let elapsedTime = Date().timeIntervalSince(startTime)
            if elapsedTime >= durationSeconds {
                print("Auto download time limit reached (\(durationMinutes) minutes)")
                break
            }
            
            print("Auto download loop iteration for number: \(currentNum)")
            let urlString = "https://prnt.sc/\(String(currentNum))"
            print("URL: \(urlString)")
            
            do {
                print("Calling downloadImage for: \(urlString)")
                let image = try await downloadImage(from: urlString)
                if let image = image {
                    await saveImage(image, withName: "\(currentNum)")
                    print("Successfully downloaded image: \(currentNum)")
                    await MainActor.run {
                        downloadedCount += 1
                    }
                } else {
                    print("Failed to download image: \(currentNum)")
                    await MainActor.run {
                        failedCount += 1
                    }
                }
            } catch {
                print("Error downloading image: \(currentNum) - \(error)")
                await MainActor.run {
                    failedCount += 1
                }
            }
            
            let currentNumCopy = currentNum
            await MainActor.run {
                currentNumber = currentNumCopy
                progress = Double(currentNumCopy - startNumber) / 100.0
            }
            
            currentNum += 1
            
            // Delay between requests
            let randomDelay = Int.random(in: 2...4)
            print("Sleeping for \(randomDelay) seconds")
            try? await Task.sleep(nanoseconds: UInt64(randomDelay) * 1_000_000_000)
        }
        
        await MainActor.run {
            isDownloading = false
        }
        print("Auto download loop ended")
    }
    
    private func downloadImages(startNumber: Int) async {
        print("downloadImages started with startNumber: \(startNumber)")
        var currentNum = startNumber
        
        while isDownloading {
            print("Download loop iteration for number: \(currentNum)")
            let urlString = "https://prnt.sc/\(String(currentNum))"
            print("URL: \(urlString)")
            
            do {
                print("Calling downloadImage for: \(urlString)")
                let image = try await downloadImage(from: urlString)
                if let image = image {
                    await saveImage(image, withName: "\(currentNum)")
                    print("Successfully downloaded image: \(currentNum)")
                    await MainActor.run {
                        downloadedCount += 1
                    }
                } else {
                    print("Failed to download image: \(currentNum)")
                    await MainActor.run {
                        failedCount += 1
                    }
                }
            } catch {
                print("Error downloading image: \(currentNum) - \(error)")
                await MainActor.run {
                    failedCount += 1
                }
            }
            
            let currentNumCopy = currentNum
            await MainActor.run {
                currentNumber = currentNumCopy
                progress = Double(currentNumCopy - startNumber) / 100.0
            }
            
            currentNum += 1
            
            // Delay between requests
            let randomDelay = Int.random(in: 2...4)
            print("Sleeping for \(randomDelay) seconds")
            try? await Task.sleep(nanoseconds: UInt64(randomDelay) * 1_000_000_000)
        }
        print("Download loop ended")
    }
    
    func downloadImage(from urlString: String) async throws -> NSImage? {
        print("downloadImage called with URL: \(urlString)")
        
        guard let url = URL(string: urlString) else { 
            print("Invalid URL: \(urlString)")
            return nil 
        }
        
        print("HTTP isteği yapılıyor...")
        
        // Configure URLSession with custom configuration
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        config.waitsForConnectivity = false
        config.httpShouldUsePipelining = false
        config.httpShouldSetCookies = true
        config.httpCookieAcceptPolicy = .always
        
        let session = URLSession(configuration: config)
        
        var request = URLRequest(url: url)
        request.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
        request.setValue("text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8", forHTTPHeaderField: "Accept")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        request.setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
        request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
        request.setValue("https://www.google.com/", forHTTPHeaderField: "Referer")
        request.setValue("keep-alive", forHTTPHeaderField: "Connection")
        request.setValue("1", forHTTPHeaderField: "Upgrade-Insecure-Requests")
        
        do {
            let (data, response) = try await session.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("HTTP Status Code: \(httpResponse.statusCode)")
                print("Response data length: \(data.count)")
            }
            
            guard let htmlString = String(data: data, encoding: .utf8) else {
                print("Failed to decode HTML")
                return nil
            }
            
            print("HTML length: \(htmlString.count)")
            
            // Extract image URL from HTML
            guard let imageUrlString = extractImageURL(from: htmlString) else {
                print("No image URL found in HTML")
                return nil
            }
            
            print("Extracted image URL: \(imageUrlString)")
            
            // Download the actual image
            guard let imageUrl = URL(string: imageUrlString) else {
                print("Invalid image URL: \(imageUrlString)")
                return nil
            }
            
            var imageRequest = URLRequest(url: imageUrl)
            imageRequest.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15", forHTTPHeaderField: "User-Agent")
            imageRequest.setValue("image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8", forHTTPHeaderField: "Accept")
            imageRequest.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
            imageRequest.setValue("gzip, deflate, br", forHTTPHeaderField: "Accept-Encoding")
            imageRequest.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            imageRequest.setValue("https://prnt.sc", forHTTPHeaderField: "Referer")
            imageRequest.setValue("keep-alive", forHTTPHeaderField: "Connection")
            
            let (imageData, imageResponse) = try await session.data(for: imageRequest)
            
            if let httpResponse = imageResponse as? HTTPURLResponse {
                print("Image HTTP Status Code: \(httpResponse.statusCode)")
                print("Image data length: \(imageData.count)")
            }
            
            guard let image = NSImage(data: imageData) else {
                print("Failed to create NSImage from data")
                return nil
            }
            
            print("Successfully created NSImage")
            return image
            
        } catch {
            print("Error downloading image: \(error)")
            throw error
        }
    }
    
    private func extractImageURL(from htmlString: String) -> String? {
        // Pattern 1: Look for imgur.com URLs
        if let range = htmlString.range(of: #"https://i\.imgur\.com/[^\"]*"#, options: .regularExpression) {
            let imageUrlString = String(htmlString[range])
            print("Found imgur URL: \(imageUrlString)")
            return imageUrlString
        }
        // Pattern 2: Look for any image URL
        else if let range = htmlString.range(of: #"https://[^\"]*\.(png|jpg|jpeg|gif|webp)"#, options: .regularExpression) {
            let imageUrlString = String(htmlString[range])
            print("Found image URL: \(imageUrlString)")
            return imageUrlString
        }
        
        print("No image URL found in HTML")
        return nil
    }
    
    private func saveImage(_ image: NSImage, withName name: String) {
        guard let tiffData = image.tiffRepresentation,
              let bitmapImage = NSBitmapImageRep(data: tiffData),
              let pngData = bitmapImage.representation(using: .png, properties: [:]) else {
            print("Failed to convert image to PNG data")
            return
        }
        
        // Use Documents directory which is accessible in sandbox
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let downloadsPath = documentsPath.appendingPathComponent("Downloads")
        
        // Create Downloads directory if it doesn't exist
        do {
            try FileManager.default.createDirectory(at: downloadsPath, withIntermediateDirectories: true, attributes: nil)
        } catch {
            print("Failed to create Downloads directory: \(error)")
            return
        }
        
        let fileURL = downloadsPath.appendingPathComponent("\(name).png")
        
        do {
            try pngData.write(to: fileURL)
            print("Image saved: \(fileURL.path)")
        } catch {
            print("Failed to save image: \(error)")
        }
    }
}

#Preview {
    ContentView()
}
