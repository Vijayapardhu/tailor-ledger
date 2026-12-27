"""Check the local site in an isolated Chromium context. No app install."""
import os
from playwright.sync_api import sync_playwright

with sync_playwright() as pw:
    browser = pw.chromium.launch()
    for width in (320, 390, 768, 1024, 1440):
        page = browser.new_page(viewport={"width":width,"height":850}, reduced_motion="reduce")
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        base = "http://127.0.0.1:"+os.environ.get("LANDING_PORT","4180")
        page.goto(base)
        assert page.evaluate("document.documentElement.scrollWidth<=innerWidth"),width
        page.locator("img").last.scroll_into_view_if_needed()
        page.locator("#preview").evaluate("img => img.decode()")
        page.locator('#switch').click()
        assert page.locator('#preview').get_attribute('src') == 'intake.png'
        page.locator("#preview").evaluate("img => img.decode()")
        page.locator('#switch').click()
        assert page.locator('#preview').get_attribute('src') == 'book.png'
        page.locator('button[lang=te]').click()
        assert "అనూష" in page.inner_text("#phrase")
        page.locator('button[lang=hi]').click()
        assert "अनुषा" in page.inner_text("#phrase")
        for i, text in [(1,'Pink bag'),(2,'500 due'),(0,'33 cm')]:
            page.locator('.steps button').nth(i).click()
            assert text in page.inner_text('.ticket h3')
            assert page.locator('.ticket g:visible').count() == 1
            assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
        if width == 1440:
            page.locator('#help').screenshot(path='mobile/build/order-example.png')
        assert not errors,errors
        assert page.request.head(base+"/.env").status==404
        assert page.request.head(base+"/mobile/README.md").ok
        apk = "https://github.com/Vijayapardhu/tailor-ledger/releases/download/v1.8.1/Kuttu-Pustakam.apk"
        assert page.locator('[data-apk]').evaluate_all("links => links.map(a => a.href)") == [apk, apk]
        if width in (390,1440):
            page.locator('button[lang=en]').click()
            page.evaluate("window.scrollTo(0,0)")
            page.screenshot(path=f"mobile/build/site-{width}.png")
        page.locator('.guide').click()
        page.wait_for_url('**/setup.html')
        assert page.locator('a[href$=".apk"]').get_attribute('href') == apk
        assert page.evaluate("document.documentElement.scrollWidth<=innerWidth")
        assert not errors, errors
        page.close()
        print(width,"passed")
    browser.close()
