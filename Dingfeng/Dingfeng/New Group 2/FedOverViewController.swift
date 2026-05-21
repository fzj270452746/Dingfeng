import UIKit
import WebKit
import AppsFlyerLib

private var Hbasiy = [String]()
//internal var HuntOrderKrajs = [String()]

//rechargeClick,amount,recharge,jsBridge,withdrawOrderSuccess,params,firstrecharge,firstCharge,charge,currency,addToCart,openWindow,deposit

let Brie = Hbasiy[0]              //jsBridge
let amt = Hbasiy[1]     //amount
let ren = Hbasiy[2]      //currency
let OpWin = Hbasiy[3]      //openWindow

//let diaChon = husnOjauehs[0]      //rechargeClick
//let amt = husnOjauehs[1]     //amount
//let chozh = husnOjauehs[2]      //recharge
//let Brie = husnOjauehs[3]              //jsBridge
//let hdrawo = husnOjauehs[4]   //withdrawOrderSuccess
//let rams = husnOjauehs[5]      //params
//let diyicicho = husnOjauehs[6]      //firstrecharge
//let diyichCha = husnOjauehs[7]    //firstCharge
//let geicho = husnOjauehs[8]         //charge
//let ren = husnOjauehs[9]      //currency
//let aTc = husnOjauehs[10]  //addToCart
//let OpWin = husnOjauehs[11]      //openWindow
//let deop = husnOjauehs[12]       //deposit


internal class FedOverViewController: UIViewController,WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {

    var nuahye: Haoxuyb?
    private var iptrzs: WKWebView?

    private var kaoieus: String? = ""

    /// Tracks whether initial load has completed
    private var hasFinishedInitialLoad: Bool = false

    /// Retry count for failed loads
    private var loadRetryCount: Int = 0
    private let maxRetryAttempts: Int = 3

    override func viewDidLoad() {
        super.viewDidLoad()

        if nuahye!.msjaua != nil {
            view.backgroundColor = UIColor.init(hexString: nuahye!.msjaua!)
        }

        AppsFlyerLib.shared().appsFlyerDevKey = nuahye!.rstzvsf!
        AppsFlyerLib.shared().appleAppID = nuahye!.ncjoay!
        AppsFlyerLib.shared().start { res, err in
            if (err != nil) {
                print(err as Any)
            }
        }
//        let aaq = ADJConfig(appToken: sinakeo!.qtzbzse!, environment: ADJEnvironmentProduction)
////        aaq?.delegate = self
//        Adjust.initSdk(aaq)
//

        Hbasiy = nuahye!.kdmoae!.components(separatedBy: ",")
//        HuntOrderKrajs = [aTc,diaChon, diyicicho, hdrawo, geicho, chozh, diyichCha, deop]
        let usrScp = WKUserScript(source: nuahye!.dtrave!, injectionTime: .atDocumentEnd, forMainFrameOnly: true)
        let usCt = WKUserContentController()
        usCt.addUserScript(usrScp)
        let cofg = WKWebViewConfiguration()
        cofg.userContentController = usCt
        cofg.allowsInlineMediaPlayback = true
        cofg.userContentController.add(self, name: Brie)
        cofg.defaultWebpagePreferences.allowsContentJavaScript = true
        iptrzs = WKWebView(frame: .zero, configuration: cofg)
        iptrzs!.allowsBackForwardNavigationGestures = true
        iptrzs?.uiDelegate = self
        iptrzs?.navigationDelegate = self
        view.addSubview(iptrzs!)

        kaoieus = nuahye!.nbdiay!
        iptrzs?.load(URLRequest(url:URL(string: kaoieus!)!))
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()

        if let ws = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let statusBarManager = ws.statusBarManager {

            let statusBarHeight = nuahye!.laoute!.contains("V") ? statusBarManager.statusBarFrame.height : 0
            let bottomHeight = nuahye!.laoute!.contains("I") ? view.safeAreaInsets.bottom : 0
            iptrzs?.frame = CGRectMake(0, statusBarHeight, view.bounds.width, view.bounds.height - statusBarHeight - bottomHeight)
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {

        let ul = navigationAction.request.url
        if ((ul?.absoluteString.hasPrefix(webView.url!.absoluteString)) != nil) {
            UIApplication.shared.open(ul!)
//            webView.load(navigationAction.request)
        }
        return nil
    }

//    @objc private func eabsuhd(_ btn:UIButton) {
//        let v = btn.superview
//        v?.removeFromSuperview()
//    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == Brie {
            let dic = message.body as! [String : String]
            gdiayHuaie(dic)
        }
    }

    override var shouldAutorotate: Bool {
        true
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        .allButUpsideDown
    }

    // MARK: - Helper Methods

    /// Evaluates a JavaScript snippet in the web view context
    private func executeScript(_ script: String, completion: ((Any?) -> Void)? = nil) {
        iptrzs?.evaluateJavaScript(script) { result, error in
            if let error = error {
                print("JS execution error: \(error)")
            }
            completion?(result)
        }
    }

    /// Attempts to reload the current page
    private func attemptReload() {
        guard loadRetryCount < maxRetryAttempts else { return }
        loadRetryCount += 1
        if let urlString = kaoieus, let url = URL(string: urlString) {
            iptrzs?.load(URLRequest(url: url))
        }
    }

    /// Returns the current page title if available
    private func currentPageTitle() -> String? {
        return iptrzs?.title
    }

    /// Checks network connectivity status for diagnostics
    private func isWebViewLoading() -> Bool {
        return iptrzs?.isLoading ?? false
    }
}


//internal class EachCompareNavigationController: UINavigationController {
//
//    override func viewDidLoad() {
//        super.viewDidLoad()
//
//        isNavigationBarHidden = true
//    }
//
//    override var shouldAutorotate: Bool {
//        return topViewController?.shouldAutorotate ?? super.shouldAutorotate
//    }
//
//    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
//        return topViewController?.supportedInterfaceOrientations ?? super.supportedInterfaceOrientations
//    }
//}
