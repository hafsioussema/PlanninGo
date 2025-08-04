const fs = require('fs');
const path = require('path');
const axios = require('axios');

const API_URL = 'http://localhost:3000/api';
let authToken = '';

async function login(email, password) {
    try {
        const response = await axios.post(`${API_URL}/auth/login`, {
            email,
            password
        });
        return response.data.token;
    } catch (error) {
        console.error('Erreur de connexion:', error.message);
        throw error;
    }
}

async function registerTestFace(userId, imagePath) {
    try {
        // Lire l'image et la convertir en base64
        const imageBuffer = fs.readFileSync(imagePath);
        const base64Image = imageBuffer.toString('base64');

        // Envoyer la requête d'enregistrement
        const response = await axios.post(
            `${API_URL}/face-recognition/register`,
            {
                userId,
                imageBase64: `data:image/jpeg;base64,${base64Image}`
            },
            {
                headers: {
                    'Authorization': `Bearer ${authToken}`
                }
            }
        );

        console.log('Visage enregistré avec succès:', response.data);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de l\'enregistrement du visage:', error.message);
        throw error;
    }
}

async function verifyTestFace(imagePath) {
    try {
        // Lire l'image et la convertir en base64
        const imageBuffer = fs.readFileSync(imagePath);
        const base64Image = imageBuffer.toString('base64');

        // Envoyer la requête de vérification
        const response = await axios.post(
            `${API_URL}/face-recognition/verify`,
            {
                imageBase64: `data:image/jpeg;base64,${base64Image}`
            }
        );

        console.log('Résultat de la vérification:', response.data);
        return response.data;
    } catch (error) {
        console.error('Erreur lors de la vérification du visage:', error.message);
        throw error;
    }
}

async function runTests() {
    try {
        // Se connecter avec un utilisateur de test
        authToken = await login('test1@example.com', 'Test123!');
        console.log('Connecté avec succès');

        // Créer le dossier de test s'il n'existe pas
        const testImagesDir = path.join(__dirname, 'test-images');
        if (!fs.existsSync(testImagesDir)) {
            fs.mkdirSync(testImagesDir);
            console.log('Créez un dossier "test-images" et ajoutez-y vos images de test.');
            console.log('Exemple: test1.jpg, test2.jpg, etc.');
            return;
        }

        // Liste des images de test
        const testImages = fs.readdirSync(testImagesDir)
            .filter(file => file.endsWith('.jpg') || file.endsWith('.png'));

        if (testImages.length === 0) {
            console.log('Aucune image de test trouvée.');
            console.log('Ajoutez des images .jpg ou .png dans le dossier test-images/');
            return;
        }

        // Tester l'enregistrement avec la première image
        console.log('\n=== Test d\'enregistrement ===');
        await registerTestFace(
            'test-user-id',
            path.join(testImagesDir, testImages[0])
        );

        // Tester la vérification avec toutes les images
        console.log('\n=== Tests de vérification ===');
        for (const image of testImages) {
            console.log(`\nTest avec l'image: ${image}`);
            await verifyTestFace(path.join(testImagesDir, image));
        }

    } catch (error) {
        console.error('Erreur lors des tests:', error);
    }
}

// Exécuter les tests
runTests();
