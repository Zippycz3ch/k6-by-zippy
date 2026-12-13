import { check } from "k6";

export async function basicChecks(page: any, response: any, testName: string) {
    const status = response?.status();
    const bodyElement = await page.$("body");
    const bodyText = await page.locator("body").innerText();

    check(page, {
        [`${testName} - response status is 200`]: () => status === 200,
        [`${testName} - body exists`]: () => bodyElement !== null,
        [`${testName} - body has content`]: () => bodyText.trim().length > 0,
    });
}
