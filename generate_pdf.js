const puppeteer = require('puppeteer');
const path = require('path');
const fs = require('fs');

(async () => {
    try {
        const browser = await puppeteer.launch();
        const page = await browser.newPage();
        
        // Read local HTML file and set content
        const htmlPath = path.join(__dirname, 'flyer.html');
        const content = fs.readFileSync(htmlPath, 'utf-8');
        await page.setContent(content, { waitUntil: 'networkidle0' });
        
        // Generate PDF
        const pdfPath = path.join(__dirname, 'Schedule_App_Flyer.pdf');
        await page.pdf({
            path: pdfPath,
            format: 'A4',
            printBackground: true,
            margin: { top: 0, right: 0, bottom: 0, left: 0 }
        });
        
        console.log(`PDF successfully generated at: ${pdfPath}`);
        await browser.close();
    } catch (error) {
        console.error('Error generating PDF:', error);
        process.exit(1);
    }
})();
