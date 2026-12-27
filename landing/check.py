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
        page.locator("summary").first.click()
        assert page.locator("details").first.get_attribute("open") is not None
        assert not errors,errors
        assert page.request.head(base+"/.env").status==404
        assert page.request.head(base+"/mobile/README.md").ok
        apk=page.request.head(base+"/Kuttu-Pustakam.apk")
        if apk.ok:
            assert int(apk.headers["content-length"])>1000000
            assert page.locator('[data-apk][download]').count() == 2
        else:
            assert page.locator('[data-apk][download]').count() == 0
        if width in (390,1440):
            page.locator('button[lang=en]').click()
            page.evaluate("window.scrollTo(0,0)")
            page.screenshot(path=f"mobile/build/site-{width}.png")
        if width == 390:
            page.route('**/Kuttu-Pustakam.apk',lambda route: route.fulfill(status=404))
            page.reload(wait_until='networkidle')
            assert page.locator('[data-apk][download]').count() == 0
            assert page.locator('[data-apk]').first.get_attribute('href') == '../mobile/README.md'
        assert not errors, errors
        page.close()
        print(width,"passed")
    browser.close()
