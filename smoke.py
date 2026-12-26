from playwright.sync_api import sync_playwright
with sync_playwright() as p:
    browser=p.chromium.launch()
    page=browser.new_page(viewport={"width":375,"height":800})
    page.set_default_timeout(3500)
    page.on("pageerror", lambda err: print(err))
    page.goto("http://127.0.0.1:4173")
    def search(q):
        page.fill("#search", q)
        return page.locator(".card").count()
    assert search("a12")==2
    assert search("test 002")==1
    assert search("Meera")==2
    assert search("missing")==0
    page.click("#add")
    for k,v in dict(customer="Demo X",contact="FAKE-99",tag="X-90",location="Bin 3",garment="Kurta",measurements="Chest 42",due="2027-02-22").items():
        page.fill('[name='+k+']',v)
    page.select_option('[name=units]',"cm")
    page.select_option('[name=status]',"Ready")
    page.click("text=Save order")
    page.reload()
    assert search("X90")==1
    page.click(".card")
    assert page.input_value("[name=units]")=="cm"
    page.fill("[name=location]","Shelf 9")
    page.click("text=Save order")
    assert search("Demo X")==1 and "Shelf 9" in page.inner_text(".card")
    assert page.evaluate("document.documentElement.scrollWidth<=375")
    page.click(".card")
    page.once("dialog",lambda d:d.accept())
    page.click("#remove")
    assert search("X90")==0
    page.route("**/enabled",lambda r:r.fulfill(body="yes"))
    page.route("**/structure",lambda r:r.fulfill(body="Unclear tag"))
    page.route("**/translate",lambda r:r.fulfill(status=502,body="Mock failure"))
    page.reload()
    page.click("#add")
    page.click("summary")
    page.fill("#note","Demo X")
    page.click("[data-act=translate]")
    page.wait_for_selector("text=Mock failure")
    page.click("[data-act=structure]")
    page.wait_for_selector("text=Unclear tag")
    assert page.input_value("[name=customer]")==""
    page.fill("[name=customer]","Demo X")
    page.click("text=Save order")
    assert page.is_visible("dialog")
    page.check("#review input")
    page.click("text=Save order")
    assert search("Demo X")==1
    browser.close()
    print("Mobile smoke passed")
