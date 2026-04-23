// This is an object that contains environment-specific variables and settings for the application.

export const environment = {
    production : false,
    appName : "Greyboard",
    version: "1.0.0:",
    apiUrl: "http://localhost:5112/api",

    // SSO — replace with your actual client IDs before deploying
    googleClientId: '881548777148-9he3eq1dkelct1fm7j4o86o1pdudnk3k.apps.googleusercontent.com',
    microsoftClientId: 'YOUR_MICROSOFT_CLIENT_ID',
    microsoftTenantId: 'common',   // or your specific tenant ID
}
