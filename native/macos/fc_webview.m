#import <WebKit/WebKit.h>

#import "fc_macos_internal.h"

@interface FCWebViewHandler
    : NSObject <FCPlatformViewHandler, WKNavigationDelegate, WKScriptMessageHandler>
@property(nonatomic, assign) uint64_t windowId;
@property(nonatomic, assign) uint64_t viewId;
@property(nonatomic, strong) WKWebView *webView;
@end

@implementation FCWebViewHandler

- (instancetype)initWithWindow:(uint64_t)windowId viewId:(uint64_t)viewId {
  self = [super init];
  if (self != nil) {
    self.windowId = windowId;
    self.viewId = viewId;
    WKWebViewConfiguration *cfg = [[WKWebViewConfiguration alloc] init];
    [cfg.userContentController addScriptMessageHandler:self
                                                  name:@"flutterCore"];
    WKWebView *webView = [[WKWebView alloc] initWithFrame:NSZeroRect
                                            configuration:cfg];
    webView.navigationDelegate = self;
    webView.allowsMagnification = YES;
    webView.allowsBackForwardNavigationGestures = YES;
    self.webView = webView;
  }
  return self;
}

- (NSView *)view {
  return self.webView;
}

- (void)applyProps:(NSDictionary *)props {
  NSString *html = props[@"html"];
  NSString *urlStr = props[@"url"];
  if ([html isKindOfClass:[NSString class]] && html.length > 0) {
    [self.webView loadHTMLString:html baseURL:nil];
  } else if ([urlStr isKindOfClass:[NSString class]] && urlStr.length > 0) {
    NSURL *url = [NSURL URLWithString:urlStr];
    if (url != nil) {
      [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
    }
  }
}

- (void)invokeMethod:(NSString *)method payload:(NSString *)payload {
  if ([method isEqualToString:@"loadUrl"]) {
    NSURL *url = [NSURL URLWithString:payload];
    if (url != nil) {
      [self.webView loadRequest:[NSURLRequest requestWithURL:url]];
    }
  } else if ([method isEqualToString:@"loadHtml"]) {
    [self.webView loadHTMLString:payload baseURL:nil];
  } else if ([method isEqualToString:@"goBack"]) {
    if (self.webView.canGoBack) [self.webView goBack];
  } else if ([method isEqualToString:@"goForward"]) {
    if (self.webView.canGoForward) [self.webView goForward];
  } else if ([method isEqualToString:@"reload"]) {
    [self.webView reload];
  } else if ([method isEqualToString:@"evalJs"]) {
    [self.webView evaluateJavaScript:payload completionHandler:nil];
  }
}

- (void)teardown {
  [self.webView.configuration.userContentController
      removeScriptMessageHandlerForName:@"flutterCore"];
  self.webView.navigationDelegate = nil;
}

#pragma mark - WKNavigationDelegate & WKScriptMessageHandler

- (void)webView:(WKWebView *)webView
    didStartProvisionalNavigation:(WKNavigation *)navigation {
  fc_emit_pv_event(self.windowId, self.viewId, @"loading", @"1");
  if (webView.URL != nil) {
    fc_emit_pv_event(self.windowId, self.viewId, @"url",
                     webView.URL.absoluteString ?: @"");
  }
}

- (void)webView:(WKWebView *)webView
    didFinishNavigation:(WKNavigation *)navigation {
  fc_emit_pv_event(self.windowId, self.viewId, @"loading", @"0");
  if (webView.title.length > 0) {
    fc_emit_pv_event(self.windowId, self.viewId, @"title", webView.title);
  }
  if (webView.URL != nil) {
    fc_emit_pv_event(self.windowId, self.viewId, @"url",
                     webView.URL.absoluteString ?: @"");
  }
}

- (void)userContentController:(WKUserContentController *)userContentController
      didReceiveScriptMessage:(WKScriptMessage *)message {
  NSString *body = [message.body isKindOfClass:[NSString class]]
                       ? (NSString *)message.body
                       : [NSString stringWithFormat:@"%@", message.body];
  fc_emit_pv_event(self.windowId, self.viewId, @"message", body ?: @"");
}

@end

void fc_webview_register(void) {
  fc_platform_view_register(
      @"webview",
      ^id<FCPlatformViewHandler>(uint64_t windowId, uint64_t viewId,
                                 NSDictionary *props) {
        return [[FCWebViewHandler alloc] initWithWindow:windowId viewId:viewId];
      });
}
