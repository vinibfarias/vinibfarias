#include <stdio.h>
#include <string.h>

/* Alvo de treino: uma "licença" simples para praticar engenharia reversa. */
static int checa_chave(const char *chave) {
    unsigned soma = 0;
    for (size_t i = 0; i < strlen(chave); i++) soma = soma * 31 + (unsigned char)chave[i];
    return soma % 1337 == 42;
}

int main(int argc, char **argv) {
    if (argc < 2) { puts("uso: hello <chave>"); return 1; }
    puts(checa_chave(argv[1]) ? "Chave valida!" : "Chave invalida.");
    return 0;
}
