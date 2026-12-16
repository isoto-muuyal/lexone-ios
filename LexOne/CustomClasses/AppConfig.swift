//
//  AppConfig.swift
//  LexOne
//
//  Admin-managed settings for the app (web API, no auth) and helpers to open external links.
//    GET app-config  → { certification_url }   (Admin → Configuración)
//    GET banners     → { banners: [{ banner_id, image, url }] }   (Admin → Banners)
//

import UIKit
import SafariServices
import SDWebImage

struct AppConfigResponse: Decodable {
    let status_code: Int?
    let certification_url: String?
    let constancia_url: String?
}

/// Links for the buttons at the bottom of the login screen (nil = not configured, button hidden).
struct LoginLinks {
    let certification: URL?   // "Solicitar certificación" (backlog #48)
    let constancia: URL?      // "Solicitar Constancia de Situación Profesional" (backlog #55)
}

struct HomeBanner: Decodable {
    let banner_id: String?
    let image: String?
    let url: String?
}

struct HomeBannersResponse: Decodable {
    let status_code: Int?
    let banners: [HomeBanner]?
}

enum AppConfig {
    /// Login-screen links set by the admin (Admin → Configuración).
    static func loginLinks(onComplete: @escaping (LoginLinks) -> Void) {
        BaseAPI().getWebDetails(subURl: APP_CONFIG_API) { result in
            guard case .success(let data) = result,
                  let response = try? JSONDecoder().decode(AppConfigResponse.self, from: data),
                  response.status_code == 200 else {
                onComplete(LoginLinks(certification: nil, constancia: nil))
                return
            }
            onComplete(LoginLinks(certification: safeWebURL(response.certification_url),
                                  constancia: safeWebURL(response.constancia_url)))
        }
    }

    static func banners(onComplete: @escaping ([HomeBanner]) -> Void) {
        BaseAPI().getWebDetails(subURl: BANNERS_API) { result in
            guard case .success(let data) = result,
                  let response = try? JSONDecoder().decode(HomeBannersResponse.self, from: data),
                  response.status_code == 200 else {
                onComplete([])
                return
            }
            onComplete((response.banners ?? []).filter { safeWebURL($0.image) != nil })
        }
    }

    /// Only absolute http(s) links are opened.
    static func safeWebURL(_ value: String?) -> URL? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty,
              let url = URL(string: value), let scheme = url.scheme?.lowercased(),
              scheme == "https" || scheme == "http" else { return nil }
        return url
    }
}

extension UIViewController {
    /// Opens a web link inside the app (Safari view).
    func openInAppBrowser(_ url: URL) {
        let safari = SFSafariViewController(url: url)
        safari.preferredControlTintColor = PRIMARY_COLOR
        present(safari, animated: true)
    }
}

/// Horizontal, paging strip of admin banners (top of the client home). Hidden when there are none.
final class HomeBannerStrip: UIView, UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    static let height: CGFloat = 120

    var onOpen: ((URL) -> Void)?
    private var banners: [HomeBanner] = []
    private var timer: Timer?
    private let pageControl = UIPageControl()
    private lazy var collection: UICollectionView = {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumLineSpacing = 0
        let view = UICollectionView(frame: .zero, collectionViewLayout: layout)
        view.isPagingEnabled = true
        view.showsHorizontalScrollIndicator = false
        view.backgroundColor = .clear
        view.register(BannerImageCell.self, forCellWithReuseIdentifier: BannerImageCell.reuseID)
        view.dataSource = self
        view.delegate = self
        return view
    }()

    override init(frame: CGRect) {
        super.init(frame: frame)
        pageControl.currentPageIndicatorTintColor = PRIMARY_COLOR
        pageControl.pageIndicatorTintColor = LINE_COLOR
        pageControl.hidesForSinglePage = true
        for subview in [collection, pageControl] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            addSubview(subview)
        }
        NSLayoutConstraint.activate([
            collection.topAnchor.constraint(equalTo: topAnchor, constant: 8),
            collection.leadingAnchor.constraint(equalTo: leadingAnchor),
            collection.trailingAnchor.constraint(equalTo: trailingAnchor),
            collection.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -14),
            pageControl.centerXAnchor.constraint(equalTo: centerXAnchor),
            pageControl.bottomAnchor.constraint(equalTo: bottomAnchor, constant: 4),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ items: [HomeBanner]) {
        banners = items
        pageControl.numberOfPages = items.count
        collection.reloadData()
        timer?.invalidate()
        if items.count > 1 {
            timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in self?.advance() }
        }
    }

    private func advance() {
        guard !banners.isEmpty, collection.bounds.width > 0 else { return }
        let next = (pageControl.currentPage + 1) % banners.count
        collection.scrollToItem(at: IndexPath(item: next, section: 0), at: .centeredHorizontally, animated: true)
        pageControl.currentPage = next
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int { banners.count }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: BannerImageCell.reuseID, for: indexPath) as! BannerImageCell
        cell.setImage(AppConfig.safeWebURL(banners[indexPath.item].image))
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, layout collectionViewLayout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath) -> CGSize {
        return collectionView.bounds.size
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        if let url = AppConfig.safeWebURL(banners[indexPath.item].url) { onOpen?(url) }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        guard scrollView.bounds.width > 0 else { return }
        pageControl.currentPage = Int(round(scrollView.contentOffset.x / scrollView.bounds.width))
    }
}

private final class BannerImageCell: UICollectionViewCell {
    static let reuseID = "BannerImageCell"
    private let imageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        imageView.contentMode = .scaleAspectFill
        imageView.clipsToBounds = true
        imageView.layer.cornerRadius = 12
        imageView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(imageView)
        NSLayoutConstraint.activate([
            imageView.topAnchor.constraint(equalTo: contentView.topAnchor),
            imageView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 15),
            imageView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -15),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setImage(_ url: URL?) {
        imageView.sd_setImage(with: url, placeholderImage: nil)
    }
}
