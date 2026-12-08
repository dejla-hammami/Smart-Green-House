<?php

namespace App\Controller;

use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\JsonResponse;
use Symfony\Component\HttpFoundation\RedirectResponse;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;

/**
 * Point d'entrée public du service.
 *
 * - `/` redirige vers la documentation Swagger au lieu de renvoyer un 404 ;
 * - `/health` fournit une sonde simple (sans accès base) pour Render/monitoring.
 */
final class HomeController extends AbstractController
{
    #[Route('/', name: 'app_home', methods: ['GET'])]
    public function index(): RedirectResponse
    {
        return $this->redirectToRoute('api_doc', [], Response::HTTP_FOUND);
    }

    #[Route('/health', name: 'app_health', methods: ['GET'])]
    public function health(): JsonResponse
    {
        return new JsonResponse([
            'status' => 'ok',
            'service' => 'Smart Greenhouse API',
            'api' => '/api',
            'docs' => '/api/docs',
        ], Response::HTTP_OK, ['Cache-Control' => 'no-store']);
    }
}
