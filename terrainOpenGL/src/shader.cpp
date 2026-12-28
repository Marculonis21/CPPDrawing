#include "shader.hpp"
#include <stdexcept>

static void checkProgramLink(GLuint program)
{
    int success;
    glGetProgramiv(program, GL_LINK_STATUS, &success);
    if (!success)
    {
        char error_message[512];

        glGetProgramInfoLog(program, 512, nullptr, error_message);
        std::cout << "Error linking program: " << error_message << "\n";
        throw std::invalid_argument("Shader program failed to link");
    }
}

ShaderProgram::~ShaderProgram()
{
    for (GLuint shader : shaders) {
        glDeleteShader(shader);
    }
    glDeleteProgram(program_ID);
}

bool ShaderProgram::checkShaderCode(GLuint shader, const std::string & shaderPath)
{
    int success;
    glGetShaderiv(shader, GL_COMPILE_STATUS, &success);
    if (!success)
    {
        char error_message[512];

        glGetShaderInfoLog(shader, 512, nullptr, error_message);
        std::cout << "Error compiling shader: " << error_message << "\n";
        std::cout << "Shader location: " << shaderPath << "\n";
        return false;
    }
    return true;
}

void ShaderProgram::addShader(const char *shaderPath, GLenum shaderType)
{
    std::string shaderCode = readShaderFile(shaderPath);
    const GLchar *code[1] {shaderCode.c_str()}; 

    GLuint shader = glCreateShader(shaderType);
    glShaderSource(shader, 1, code, NULL);
    glCompileShader(shader);

    if (!checkShaderCode(shader, shaderPath)) 
    {
        throw std::invalid_argument("Encountered incorrect shader code");
    }

    glAttachShader(program_ID, shader);
    shaders.push_back(shader);
}

void ShaderProgram::linkProgram()
{
    glLinkProgram(program_ID);
    checkProgramLink(program_ID);
}

void ShaderProgram::use()
{
    glUseProgram(program_ID);
}

std::string ShaderProgram::readShaderFile(const char * file_path)
{
    std::string code;
    std::ifstream shader_file(file_path, std::ios::in);
 
    if (!shader_file)
    {
        std::cout << "Failed to open shader file: " << file_path << "\n";
        return "";
    }
 
    std::string line = "";
    while (std::getline(shader_file, line))
    {
        code.append(line + '\n');
    }
         
    shader_file.close();
    return code;
}

void ShaderProgram::set_int(const std::string & name, int value) const
{
    glUniform1i(glGetUniformLocation(program_ID, name.c_str()), value);
}

void ShaderProgram::set_float(const std::string & name, float value) const
{
    glUniform1f(glGetUniformLocation(program_ID, name.c_str()), value);
}

void ShaderProgram::set_vec3(const std::string & name, glm::vec3 vec) const
{
    glUniform3f(glGetUniformLocation(program_ID, name.c_str()), vec.x, vec.y, vec.z);
}

void ShaderProgram::set_vec4(const std::string & name, glm::vec4 vec) const
{
    glUniform4f(glGetUniformLocation(program_ID, name.c_str()), vec.x, vec.y, vec.z, vec.w);
}

void ShaderProgram::set_mat4(const std::string & name, glm::mat4 mat) const
{
    glUniformMatrix4fv(glGetUniformLocation(program_ID, name.c_str()), 1, GL_FALSE, &mat[0][0]);
}

Shader::Shader(const std::vector<std::pair<const char *, GLenum>> & stages)
{
    this->program_ID = glCreateProgram();

    for (const auto & [path, type] : stages) {
        addShader(path, type);
    }
    linkProgram();
}

Compute::Compute(const char * compute_shader_path)
{
    this->program_ID = glCreateProgram();

    addShader(compute_shader_path, GL_COMPUTE_SHADER);
    linkProgram();
}

void Compute::dispatch(GLuint workGroup_X, GLuint workGroup_Y, GLuint workGroup_Z)
{
    glUseProgram(program_ID);
    glDispatchCompute(workGroup_X, workGroup_Y, workGroup_Z);
}

void Compute::wait()
{
    glMemoryBarrier(GL_ALL_BARRIER_BITS);
}
